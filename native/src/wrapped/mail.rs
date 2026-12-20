//! Send Apolloon Wrapped story images by SMTP (Gmail by default, or a local server in tests).
use crate::{
    db::{Result, now},
    wrapped::manifest::{
        WrappedManifestEntry, mailable_cards, read_manifest, write_manifest,
    },
};
use lettre::{
    Message, SmtpTransport, Transport,
    message::{Attachment, MultiPart, SinglePart, header::ContentType},
    transport::smtp::{
        authentication::Credentials,
        client::{Tls, TlsParameters},
    },
};
use std::{
    fs,
    path::PathBuf,
    thread,
    time::Duration,
};

const NAVY: &str = "#0a1037";
const TEXT: &str = "#262a3b";
const GREY: &str = "#f2f3f7";
const LOGO_BYTES: &[u8] = include_bytes!("../../assets/wrapped-mail-logo.png");

#[derive(Debug, Clone)]
pub struct SmtpServer {
    pub host: String,
    pub port: u16,
    pub secure: bool,
    pub reject_unauthorized: bool,
}

impl SmtpServer {
    pub fn gmail() -> Self {
        Self {
            host: "smtp.gmail.com".into(),
            port: 465,
            secure: true,
            reject_unauthorized: true,
        }
    }
}

#[derive(Debug, Clone)]
pub struct WrappedMailInput {
    pub folder: PathBuf,
    pub from: String,
    pub password: String,
    pub subject: String,
    pub text: String,
    pub test_only: bool,
}

#[derive(Debug, Clone)]
pub struct WrappedMailProgress {
    pub done: usize,
    pub total: usize,
    pub card: WrappedManifestEntry,
    pub to: String,
    pub error: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FailedMail {
    pub name: String,
    pub error: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WrappedMailResult {
    pub sent: usize,
    pub left: usize,
    pub failed: Vec<FailedMail>,
    pub stopped: Option<String>,
}

pub fn send_wrapped_mails<F>(
    input: &WrappedMailInput,
    server: &SmtpServer,
    delay: Duration,
    mut on_progress: F,
) -> Result<WrappedMailResult>
where
    F: FnMut(WrappedMailProgress),
{
    let mut manifest = read_manifest(&input.folder)
        .ok_or_else(|| "Geen kaarten in deze map. Maak eerst de kaarten.".to_string())?;

    let queue_ids: Vec<String> = if input.test_only {
        manifest
            .cards
            .first()
            .map(|c| vec![c.card.runner_id.clone()])
            .unwrap_or_default()
    } else {
        mailable_cards(&manifest)
            .into_iter()
            .map(|c| c.card.runner_id.clone())
            .collect()
    };

    let transport = build_transport(server, &input.from, &input.password)?;
    let total = queue_ids.len();
    let mut result = WrappedMailResult {
        sent: 0,
        left: total,
        failed: Vec::new(),
        stopped: None,
    };

    let _from: lettre::message::Mailbox = input
        .from
        .parse()
        .map_err(|e| format!("Ongeldig afzenderadres: {e}"))?;

    for (index, runner_id) in queue_ids.iter().enumerate() {
        if index > 0 && !delay.is_zero() {
            thread::sleep(delay);
        }
        let card_pos = manifest
            .cards
            .iter()
            .position(|c| c.card.runner_id == *runner_id)
            .expect("queued runner in manifest");
        let card_snapshot = manifest.cards[card_pos].clone();
        let to = if input.test_only {
            input.from.clone()
        } else {
            card_snapshot.card.email.clone()
        };

        let email = match build_message(input, &card_snapshot, &to) {
            Ok(email) => email,
            Err(reason) => {
                result.failed.push(FailedMail {
                    name: card_snapshot.card.name.clone(),
                    error: reason.clone(),
                });
                if !input.test_only {
                    manifest.cards[card_pos].error = Some(reason.clone());
                    write_manifest(&input.folder, &manifest)?;
                }
                on_progress(WrappedMailProgress {
                    done: index + 1,
                    total,
                    card: manifest.cards[card_pos].clone(),
                    to,
                    error: Some(reason),
                });
                continue;
            }
        };
        match transport.send(&email) {
            Ok(_) => {
                result.sent += 1;
                if !input.test_only {
                    manifest.cards[card_pos].sent_at = Some(now());
                    manifest.cards[card_pos].error = None;
                    write_manifest(&input.folder, &manifest)?;
                }
                on_progress(WrappedMailProgress {
                    done: index + 1,
                    total,
                    card: manifest.cards[card_pos].clone(),
                    to,
                    error: None,
                });
            }
            Err(error) => {
                if let Some(stop) = stopping_reason(&error) {
                    result.stopped = Some(stop);
                    break;
                }
                let reason = error.to_string();
                result.failed.push(FailedMail {
                    name: card_snapshot.card.name.clone(),
                    error: reason.clone(),
                });
                if !input.test_only {
                    manifest.cards[card_pos].error = Some(reason.clone());
                    write_manifest(&input.folder, &manifest)?;
                }
                on_progress(WrappedMailProgress {
                    done: index + 1,
                    total,
                    card: manifest.cards[card_pos].clone(),
                    to,
                    error: Some(reason),
                });
            }
        }
    }

    result.left = if input.test_only {
        0
    } else {
        mailable_cards(&manifest).len()
    };
    Ok(result)
}

fn build_transport(server: &SmtpServer, from: &str, password: &str) -> Result<SmtpTransport> {
    let creds = Credentials::new(from.to_string(), password.to_string());
    if server.secure {
        let mut tls_builder = TlsParameters::builder(server.host.clone());
        if !server.reject_unauthorized {
            tls_builder = tls_builder.dangerous_accept_invalid_certs(true);
        }
        let tls = tls_builder.build_rustls().map_err(|e| e.to_string())?;
        Ok(SmtpTransport::builder_dangerous(&server.host)
            .port(server.port)
            .tls(Tls::Wrapper(tls))
            .credentials(creds)
            .build())
    } else {
        Ok(SmtpTransport::builder_dangerous(&server.host)
            .port(server.port)
            .credentials(creds)
            .build())
    }
}

fn build_message(
    input: &WrappedMailInput,
    entry: &WrappedManifestEntry,
    to: &str,
) -> Result<Message> {
    let paragraphs = input
        .text
        .split("\n\n")
        .filter(|p| !p.trim().is_empty())
        .map(|paragraph| {
            format!(
                r#"<p style="margin:0 0 16px">{}</p>"#,
                escape_html(paragraph).replace('\n', "<br>")
            )
        })
        .collect::<Vec<_>>()
        .join("");

    let cells: Vec<String> = entry
        .card
        .files
        .iter()
        .enumerate()
        .map(|(index, _)| {
            format!(
                r#"<td style="padding:6px"><img src="cid:wrapped-{n}" alt="Jouw 24u Wrapped, deel {n}" width="220" style="display:block;width:220px;max-width:100%;height:auto;border:0;border-radius:8px"></td>"#,
                n = index + 1
            )
        })
        .collect();

    let pages = cells
        .chunks(2)
        .map(|row| format!("<tr>{}</tr>", row.join("")))
        .collect::<Vec<_>>()
        .join("");

    let html = format!(
        r#"<!doctype html>
<html lang="nl"><head><meta name="color-scheme" content="light"><meta name="supported-color-schemes" content="light"></head>
<body style="margin:0;padding:0;background:{GREY}">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:{GREY}"><tr><td align="center" style="padding:24px 12px">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:520px;background:#ffffff;border-radius:12px;font-family:Helvetica,Arial,sans-serif;color:{TEXT}">
<tr><td style="padding:28px 28px 6px"><img src="cid:apolloon-logo" alt="Apolloon" width="130" style="display:block;border:0;width:130px;height:auto"></td></tr>
<tr><td style="padding:20px 28px 4px;font-size:16px;line-height:1.55;color:{TEXT}">{paragraphs}</td></tr>
<tr><td align="center" style="padding:0 22px 18px"><table role="presentation" cellpadding="0" cellspacing="0">{pages}</table></td></tr>
<tr><td style="padding:0 28px 28px"><table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr><td align="center" bgcolor="{NAVY}" style="background:{NAVY};border-radius:8px"><a href="https://www.instagram.com/" style="display:block;padding:13px 24px;color:#ffffff;text-decoration:none;font-weight:bold;font-size:16px">Open Instagram</a></td></tr></table></td></tr>
<tr><td style="padding:0 28px 30px;font-size:16px;line-height:1.55;color:{TEXT}">Met trotse groeten,<br><strong style="color:{NAVY}">Het hele Apolloon-team</strong></td></tr>
</table>
<p style="margin:16px 0 0;font-family:Helvetica,Arial,sans-serif;font-size:12px;color:#8a8fa3">Apolloon, 24 Urenloop</p>
</td></tr></table>
</body></html>"#
    );

    let plain = format!(
        "{}\n\nMet trotse groeten,\nHet hele Apolloon-team",
        input.text
    );
    let png_type = ContentType::parse("image/png").map_err(|e| e.to_string())?;

    let mut related = MultiPart::related()
        .multipart(
            MultiPart::alternative()
                .singlepart(SinglePart::plain(plain))
                .singlepart(SinglePart::html(html)),
        )
        .singlepart(
            Attachment::new_inline("apolloon-logo".into())
                .body(LOGO_BYTES.to_vec(), png_type.clone()),
        );

    let mut file_bytes = Vec::with_capacity(entry.card.files.len());
    for (index, file) in entry.card.files.iter().enumerate() {
        let bytes = fs::read(input.folder.join(file))
            .map_err(|e| format!("Kan {file} niet lezen: {e}"))?;
        related = related.singlepart(
            Attachment::new_inline(format!("wrapped-{}", index + 1))
                .body(bytes.clone(), png_type.clone()),
        );
        file_bytes.push((file.clone(), bytes));
    }

    let mut mixed = MultiPart::mixed().multipart(related);
    for (file, bytes) in file_bytes {
        mixed = mixed.singlepart(Attachment::new(file).body(bytes, png_type.clone()));
    }

    Message::builder()
        .from(input.from.parse().map_err(|e| format!("Ongeldig afzenderadres: {e}"))?)
        .to(to.parse().map_err(|e| format!("Ongeldig adres {to}: {e}"))?)
        .subject(&input.subject)
        .multipart(mixed)
        .map_err(|e| e.to_string())
}

fn stopping_reason(error: &lettre::transport::smtp::Error) -> Option<String> {
    let text = error.to_string();
    let lower = text.to_lowercase();
    if error.status().is_some_and(|s| s.to_string() == "535")
        || lower.contains("authentication")
        || lower.contains("invalid login")
        || lower.contains("username and password not accepted")
    {
        return Some(
            "Wachtwoord of adres klopt niet. Gebruik een app-wachtwoord van Google, niet het gewone wachtwoord."
                .into(),
        );
    }
    // A full inbox or an unknown address only concerns this runner, even when it says "quota".
    if error.status().is_some() && recipient_mailbox_error(&text) {
        return None;
    }
    if lower.contains("quota") || lower.contains("limit") {
        return Some(
            "Gmail laat vandaag geen mails meer door. Probeer morgen opnieuw; wie al een mail kreeg, krijgt er geen tweede."
                .into(),
        );
    }
    if error.is_client()
        || error.is_timeout()
        || lower.contains("tls")
        || lower.contains("connection")
        || lower.contains("connect")
        || lower.contains("dns")
    {
        return Some(
            "Geen verbinding met Gmail. Controleer de internetverbinding en probeer opnieuw."
                .into(),
        );
    }
    None
}

/// RFC 3463 enhanced status X.1.* (address) or X.2.* (mailbox), e.g. "permanent error (552): 5.2.2 …".
fn recipient_mailbox_error(text: &str) -> bool {
    let Some((_, message)) = text.split_once("): ") else {
        return false;
    };
    let code = message.split_whitespace().next().unwrap_or("");
    let mut parts = code.split('.');
    matches!(
        (parts.next(), parts.next(), parts.next(), parts.next()),
        (Some("4" | "5"), Some("1" | "2"), Some(detail), None)
            if !detail.is_empty() && detail.chars().all(|c| c.is_ascii_digit())
    )
}

fn escape_html(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    for ch in text.chars() {
        match ch {
            '&' => out.push_str("&#38;"),
            '<' => out.push_str("&#60;"),
            '>' => out.push_str("&#62;"),
            '"' => out.push_str("&#34;"),
            '\'' => out.push_str("&#39;"),
            _ => out.push(ch),
        }
    }
    out
}
