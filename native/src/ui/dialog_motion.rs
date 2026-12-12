//! How every dialog appears and goes: the card grows from 96 % with a fade, its dimmed backdrop
//! fades on the same springs. Rune turns this into a short fade under Reduce Motion, and commits
//! caused by the server mount instantly, so only the operator's own action animates. A dialog
//! removed together with the layer that holds it still plays its exit; `motion_gate` checks that.
use rune::{El, Spring, SpringPair, Transition};

fn springs() -> SpringPair {
    SpringPair::new(Spring::new(0.2, 0.0), Spring::new(0.15, 0.0))
}

/// The dialog card itself.
pub(super) fn card(el: El) -> El {
    el.transition(Transition::scale(0.96).springs(springs()))
}

/// The window-sized dimmed layer behind a dialog: a fade only, never scaled.
pub(super) fn scrim(el: El) -> El {
    el.transition(Transition::opacity().springs(springs()))
}
