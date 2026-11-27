//! Deleting a whole chat on this phone: its messages, files and calls and
//! its entry in the conversation list. The other people keep theirs; a new
//! message brings the chat back.

use std::collections::HashSet;

use presage::store::{ContentExt, ContentsStore};

use crate::convert;
use crate::files;
use crate::threads::parse_thread_key;
use crate::titles::SignalManager;
use crate::worker::{threads_event, Shared};

pub async fn delete_chat(manager: &mut SignalManager, shared: &Shared, key: &str) {
    // The chat and the phone number chats that were joined into it.
    let keys = shared.index.borrow_mut().remove(key);
    let mut store = manager.store().clone();
    let mut stamps = HashSet::new();
    for chat in &keys {
        let Some(thread) = parse_thread_key(chat) else {
            continue;
        };
        if let Ok(contents) = store.messages(&thread, ..).await {
            for content in contents.filter_map(Result::ok) {
                stamps.insert(content.timestamp());
                if let Some(ts) = convert::data(&content).and_then(|data| data.timestamp) {
                    stamps.insert(ts);
                }
            }
        }
        if let Err(error) = store.clear_thread(&thread).await {
            shared.sink.error("deleteChat", error);
        }
        shared.calls.borrow_mut().remove_thread(chat);
        shared.unread.borrow_mut().remove(chat);
    }
    files::remove_messages(&shared.attachments_dir, &stamps);
    tracing::info!(messages = stamps.len(), "chat deleted");
    shared.sink.emit(threads_event(shared));
}
