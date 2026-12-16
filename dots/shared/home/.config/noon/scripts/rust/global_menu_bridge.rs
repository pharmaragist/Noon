use atspi::proxy::accessible::ObjectRefExt;
use atspi::proxy::proxy_ext::ProxyExt;
use atspi::{AccessibilityConnection, ObjectRefOwned, Role, State};
use serde::{Deserialize, Serialize};
use std::collections::VecDeque;
use std::io::{BufRead, Write};
use tokio::time::{sleep, Duration};

#[derive(Deserialize)]
struct Req {
    cmd: String,
    app: String,
    path: Option<String>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct MenuItem {
    #[serde(rename = "type")]
    kind: &'static str,
    #[serde(skip_serializing_if = "Option::is_none")]
    label: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    path: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    enabled: Option<bool>,
    #[serde(skip_serializing_if = "Option::is_none")]
    has_submenu: Option<bool>,
    #[serde(skip_serializing_if = "Option::is_none")]
    children: Option<Vec<MenuItem>>,
}

fn emit(v: serde_json::Value) {
    println!("{v}");
    let _ = std::io::stdout().flush();
}

async fn find_app(a11y: &AccessibilityConnection, target: &str) -> Option<ObjectRefOwned> {
    let t = target.to_lowercase();
    let short = t.rsplit('.').next().unwrap_or(&t);
    let root = a11y.root_accessible_on_registry().await.ok()?;
    let children = root.get_children().await.ok()?;
    for obj in children {
        if let Ok(proxy) = obj.as_accessible_proxy(a11y.connection()).await {
            let name = proxy.name().await.unwrap_or_default().trim().to_lowercase();
            if name.is_empty() {
                continue;
            }
            if name == t || name == short || name.contains(short) || t.contains(&name) {
                return Some(obj);
            }
        }
    }
    None
}

async fn find_menubar(
    a11y: &AccessibilityConnection,
    app: ObjectRefOwned,
) -> Option<ObjectRefOwned> {
    let mut queue = VecDeque::from([(app, 0u8)]);
    while let Some((obj, depth)) = queue.pop_front() {
        let Ok(node) = obj.as_accessible_proxy(a11y.connection()).await else {
            continue;
        };
        if node.get_role().await.ok() == Some(Role::MenuBar) {
            drop(node);
            return Some(obj);
        }
        if depth >= 5 {
            continue;
        }
        if let Ok(children) = node.get_children().await {
            for child in children {
                queue.push_back((child, depth + 1));
            }
        }
    }
    None
}

async fn node_at(
    a11y: &AccessibilityConnection,
    mb: ObjectRefOwned,
    path: &str,
) -> Option<ObjectRefOwned> {
    let mut cur = mb;
    for part in path.split('.').filter(|s| !s.is_empty()) {
        let idx: usize = part.parse().ok()?;
        let next = {
            let proxy = cur.as_accessible_proxy(a11y.connection()).await.ok()?;
            proxy.get_children().await.ok()?.into_iter().nth(idx)?
        };
        cur = next;
    }
    Some(cur)
}

fn dump_children<'a>(
    a11y: &'a AccessibilityConnection,
    obj: ObjectRefOwned,
    prefix: String,
    depth: u8,
) -> std::pin::Pin<Box<dyn std::future::Future<Output = Vec<MenuItem>> + 'a>> {
    Box::pin(async move {
        let mut out = Vec::new();
        let children = {
            let Ok(node) = obj.as_accessible_proxy(a11y.connection()).await else {
                return out;
            };
            let Ok(list) = node.get_children().await else {
                return out;
            };
            list
        };
        for (i, child) in children.into_iter().enumerate() {
            let (role, label, child_count, enabled) = {
                let Ok(c) = child.as_accessible_proxy(a11y.connection()).await else {
                    continue;
                };
                let role = c.get_role().await.unwrap_or(Role::Invalid);
                if role == Role::Separator {
                    (role, String::new(), 0, true)
                } else {
                    let label = c.name().await.unwrap_or_default().trim().to_string();
                    let child_count = c.child_count().await.unwrap_or(0);
                    let enabled = c
                        .get_state()
                        .await
                        .map(|s| s.contains(State::Enabled))
                        .unwrap_or(true);
                    (role, label, child_count, enabled)
                }
            };
            let p = if prefix.is_empty() {
                i.to_string()
            } else {
                format!("{prefix}.{i}")
            };
            if role == Role::Separator {
                out.push(MenuItem {
                    kind: "separator",
                    label: None,
                    path: None,
                    enabled: None,
                    has_submenu: None,
                    children: None,
                });
                continue;
            }
            if label.is_empty() {
                continue;
            }
            let has_sub = child_count > 0 || role == Role::Menu;
            let kids = if depth < 1 && child_count > 0 {
                dump_children(a11y, child, p.clone(), depth + 1).await
            } else {
                Vec::new()
            };
            out.push(MenuItem {
                kind: "standard",
                label: Some(label),
                path: Some(p),
                enabled: Some(enabled),
                has_submenu: Some(has_sub),
                children: Some(kids),
            });
        }
        out
    })
}

async fn handle(a11y: &AccessibilityConnection, line: &str) {
    let Ok(req) = serde_json::from_str::<Req>(line.trim()) else {
        return;
    };
    let Some(app) = find_app(a11y, &req.app).await else {
        if req.cmd == "list" {
            emit(serde_json::json!({ "cmd": "list", "app": req.app, "items": [] }));
        }
        return;
    };
    let Some(mb) = find_menubar(a11y, app).await else {
        if req.cmd == "list" {
            emit(serde_json::json!({ "cmd": "list", "app": req.app, "items": [] }));
        }
        return;
    };

    match req.cmd.as_str() {
        "list" => {
            let items = dump_children(a11y, mb, String::new(), 0).await;
            emit(serde_json::json!({ "cmd": "list", "app": req.app, "items": items }));
        }
        "sub" => {
            let path = req.path.unwrap_or_default();
            if let Some(n) = node_at(a11y, mb, &path).await {
                if let Ok(p) = n.as_accessible_proxy(a11y.connection()).await {
                    if p.child_count().await.unwrap_or(0) == 0 {
                        if let Ok(proxies) = p.proxies().await {
                            if let Ok(action) = proxies.action().await {
                                let _ = action.do_action(0).await;
                                sleep(Duration::from_millis(40)).await;
                            }
                        }
                    }
                }
                let items = dump_children(a11y, n, path.clone(), 0).await;
                emit(serde_json::json!({ "cmd": "sub", "path": path, "items": items }));
            } else {
                emit(serde_json::json!({ "cmd": "sub", "path": path, "items": [] }));
            }
        }
        "act" => {
            let path = req.path.unwrap_or_default();
            if let Some(n) = node_at(a11y, mb, &path).await {
                if let Ok(p) = n.as_accessible_proxy(a11y.connection()).await {
                    if let Ok(proxies) = p.proxies().await {
                        if let Ok(action) = proxies.action().await {
                            let _ = action.do_action(0).await;
                        }
                    }
                }
            }
        }
        _ => {}
    }
}

fn main() {
    let Ok(rt) = tokio::runtime::Runtime::new() else {
        return;
    };
    let Ok(a11y) = rt.block_on(AccessibilityConnection::new()) else {
        return;
    };
    for line in std::io::stdin().lock().lines().map_while(Result::ok) {
        rt.block_on(handle(&a11y, &line));
    }
}
