//! `manifest.json` in the Wrapped folder: who has which images and who already got them by mail.
use crate::db::Result;
use serde::{Deserialize, Serialize};
use std::{
    collections::BTreeMap,
    fs,
    path::Path,
};

pub const MANIFEST_FILE: &str = "manifest.json";

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct WrappedCard {
    pub runner_id: String,
    pub runner_number: Option<String>,
    pub name: String,
    pub email: String,
    pub email_valid: bool,
    pub refused_contact: bool,
    pub files: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct WrappedManifestEntry {
    #[serde(flatten)]
    pub card: WrappedCard,
    pub sent_at: Option<i64>,
    pub error: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct WrappedManifest {
    pub made_at: i64,
    pub cards: Vec<WrappedManifestEntry>,
}

pub fn read_manifest(folder: &Path) -> Option<WrappedManifest> {
    let raw = fs::read_to_string(folder.join(MANIFEST_FILE)).ok()?;
    serde_json::from_str(&raw).ok()
}

pub fn write_manifest(folder: &Path, manifest: &WrappedManifest) -> Result<()> {
    let target = folder.join(MANIFEST_FILE);
    let temporary = folder.join(format!("{MANIFEST_FILE}.tmp"));
    let mut json = serde_json::to_string_pretty(manifest).map_err(|e| e.to_string())?;
    json.push('\n');
    fs::write(&temporary, json).map_err(|e| e.to_string())?;
    fs::rename(&temporary, &target).map_err(|e| e.to_string())?;
    Ok(())
}

pub fn merge_manifest(
    previous: Option<&WrappedManifest>,
    cards: &[WrappedCard],
    made_at: i64,
    match_runner_identity: bool,
) -> Result<WrappedManifest> {
    let mut by_runner: BTreeMap<String, WrappedManifestEntry> = previous
        .map(|m| {
            m.cards
                .iter()
                .map(|entry| (entry.card.runner_id.clone(), entry.clone()))
                .collect()
        })
        .unwrap_or_default();

    for card in cards {
        let matches: Vec<&WrappedManifestEntry> = if match_runner_identity {
            previous
                .map(|m| {
                    m.cards
                        .iter()
                        .filter(|entry| {
                            if card.runner_number.is_some() {
                                exported_number(entry.card.runner_number.as_deref())
                                    == exported_number(card.runner_number.as_deref())
                            } else {
                                entry.card.runner_number.is_none() && entry.card.name == card.name
                            }
                        })
                        .collect()
                })
                .unwrap_or_default()
        } else {
            Vec::new()
        };

        if matches.len() > 1 {
            let label = card.runner_number.as_deref().unwrap_or(&card.name);
            return Err(format!(
                "Meerdere kaarten met lopernummer {label}. Gebruik een nieuwe uitvoermap."
            ));
        }

        let existing = by_runner
            .get(&card.runner_id)
            .cloned()
            .or_else(|| matches.first().copied().cloned());
        let runner_id = existing
            .as_ref()
            .map(|e| e.card.runner_id.clone())
            .unwrap_or_else(|| card.runner_id.clone());
        let mut updated = card.clone();
        updated.runner_id = runner_id.clone();
        by_runner.insert(
            runner_id,
            WrappedManifestEntry {
                card: updated,
                sent_at: existing.as_ref().and_then(|e| e.sent_at),
                error: existing.as_ref().and_then(|e| e.error.clone()),
            },
        );
    }

    let mut entries: Vec<WrappedManifestEntry> = by_runner.into_values().collect();
    entries.sort_by(|a, b| {
        let fa = a.card.files.first().map(String::as_str).unwrap_or("");
        let fb = b.card.files.first().map(String::as_str).unwrap_or("");
        fa.to_lowercase().cmp(&fb.to_lowercase()).then_with(|| fa.cmp(fb))
    });
    Ok(WrappedManifest {
        made_at,
        cards: entries,
    })
}

pub fn mailable_cards(manifest: &WrappedManifest) -> Vec<&WrappedManifestEntry> {
    manifest
        .cards
        .iter()
        .filter(|entry| {
            entry.card.email_valid && !entry.card.refused_contact && entry.sent_at.is_none()
        })
        .collect()
}

fn exported_number(value: Option<&str>) -> Option<String> {
    let raw = value?;
    if !raw.is_empty() && raw.chars().all(|c| c.is_ascii_digit()) {
        raw.parse::<u64>().ok().map(|n| n.to_string())
    } else {
        Some(raw.to_string())
    }
}
