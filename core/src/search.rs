//! Searching the stored messages of all chats for a piece of text.

use presage::libsignal_service::content::Content;
use presage::libsignal_service::protocol::ServiceId;
use presage::store::ContentsStore;
use serde_json::{json, Value};

use crate::convert;
use crate::history::edits_by_message;
use crate::threads::parse_thread_key;
use crate::titles::SignalManager;
use crate::worker::Shared;

/// Matches handed to the app, newest first.
const SEARCH_LIMIT: usize = 200;

/// Emits "searchResults" {query, results: [{thread, title, ts, text,
/// outgoing}]}: the messages whose current text contains `query`, ignoring
/// case.
pub async fn search(manager: &mut SignalManager, shared: &Shared, query: &str) {
    let needle = query.trim().to_lowercase();
    let mut found: Vec<Value> = Vec::new();
    if !needle.is_empty() {
        let own: ServiceId = manager.registration_data().service_ids.aci().into();
        let chats = shared.index.borrow().listed();
        for (key, title) in chats {
            search_chat(manager, &own, &key, &title, &needle, &mut found).await;
        }
    }
    found.sort_by_key(|row| std::cmp::Reverse(row["ts"].as_u64().unwrap_or_default()));
    found.truncate(SEARCH_LIMIT);
    shared.sink.emit(json!({ "ev": "searchResults", "query": query, "results": found }));
}

async fn search_chat(
    manager: &mut SignalManager,
    own: &ServiceId,
    key: &str,
    title: &str,
    needle: &str,
    found: &mut Vec<Value>,
) {
    let Some(thread) = parse_thread_key(key) else {
        return;
    };
    let contents: Vec<Content> = match manager.store().messages(&thread, ..).await {
        Ok(iter) => iter.filter_map(Result::ok).collect(),
        Err(error) => return tracing::warn!(%error, "search: could not read a chat"),
    };
    let edits = edits_by_message(&contents);
    for view in contents.iter().filter_map(|c| convert::view(c, own)) {
        let text = edits.get(&view.ts).unwrap_or(&view.text);
        if text.to_lowercase().contains(needle) {
            found.push(json!({ "thread": key, "title": title, "ts": view.ts, "text": text,
                               "outgoing": view.outgoing }));
        }
    }
}
