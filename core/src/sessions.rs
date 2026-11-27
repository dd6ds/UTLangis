//! Recovery from broken encryption sessions. When a contact's phone cannot
//! decrypt our messages (it answers with a decryption error), or we cannot
//! decrypt theirs, the session with them is dropped and a new one is started
//! with an empty message, as Signal's own apps do. Otherwise every further
//! message would fail the same way.

use std::collections::HashMap;
use std::time::{Duration, Instant};

use presage::libsignal_service::prelude::SessionStoreExt;
use presage::libsignal_service::protocol::ServiceId;
use presage::proto::NullMessage;
use presage::store::Store;
use serde_json::json;

use crate::commands::now_millis;
use crate::titles::{self, SignalManager};
use crate::worker::Shared;

/// A contact's session is renewed at most this often, so that a phone that
/// keeps failing does not start a loop.
const MIN_INTERVAL: Duration = Duration::from_secs(600);

#[derive(Default)]
pub struct SessionResets {
    last: HashMap<String, Instant>,
}

pub async fn reset(
    manager: &mut SignalManager,
    shared: &Shared,
    resets: &mut SessionResets,
    contact: ServiceId,
) {
    let key = contact.service_id_string();
    if resets.last.get(&key).is_some_and(|at| at.elapsed() < MIN_INTERVAL) {
        return;
    }
    resets.last.insert(key, Instant::now());
    match manager.store().aci_protocol_store().delete_all_sessions(&contact).await {
        Ok(count) => tracing::info!(count, "renewing the session with a contact"),
        Err(error) => return tracing::warn!(%error, "could not drop a broken session"),
    }
    // The empty message carries the new session to the contact's phone.
    let empty = NullMessage { padding: Some(vec![0; 32]) };
    if let Err(error) = manager.send_message(contact, empty, now_millis()).await {
        tracing::warn!(%error, "could not start a new session");
    }
    // Shown as a note in the app; the name is kept out of the log.
    let name = titles::contact_name(manager, &contact).await;
    shared.sink.emit(json!({ "ev": "error", "action": "receive", "kind": "sessionReset",
                             "message": name }));
}
