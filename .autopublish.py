#!/usr/bin/env python3
"""
风林集 · 自动发布守护
由 launchd 每 20 秒调用一次。检测 src/content/blog 下 md 文件的变化，
变化稳定后自动 git commit + push，GitHub Actions 接管部署。
状态记录在 .autopublish-state.json，日志在 .autopublish.log。
"""
import os, sys, json, hashlib, subprocess, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BLOG = ROOT / "src/content/blog"
STATE = ROOT / ".autopublish-state.json"
LOG = ROOT / ".autopublish.log"
PAUSE = ROOT / ".autopublish-pause"


def log(msg):
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(f"{time.strftime('%Y-%m-%d %H:%M:%S')} {msg}\n")


def snapshot():
    """返回 {文件名: (mtime, size)} 的快照"""
    snap = {}
    for p in sorted(BLOG.glob("*.md")):
        st = p.stat()
        snap[p.name] = (st.st_mtime, st.st_size)
    return snap


def load_state():
    try:
        return json.loads(STATE.read_text(encoding="utf-8"))
    except Exception:
        return {}


def save_state(state):
    STATE.write_text(json.dumps(state, ensure_ascii=False), encoding="utf-8")


def git(*args):
    r = subprocess.run(["/usr/bin/git", *args], cwd=ROOT,
                       capture_output=True, text=True, timeout=60)
    return r.returncode, (r.stdout + r.stderr).strip()


def push():
    """带重试的推送：代理优先，失败退直连"""
    for attempt in range(3):
        code, out = git("push", "origin", "main")
        if code == 0:
            return True, out
        log(f"push 代理失败 #{attempt+1}: {out[-200:]}")
        time.sleep(3)
    # 直连兜底
    env = dict(os.environ)
    for k in ["HTTPS_PROXY", "HTTP_PROXY", "ALL_PROXY", "https_proxy", "http_proxy", "all_proxy"]:
        env.pop(k, None)
    try:
        r = subprocess.run(["/usr/bin/git", "push", "origin", "main"], cwd=ROOT,
                           capture_output=True, text=True, timeout=60, env=env)
        if r.returncode == 0:
            return True, (r.stdout + r.stderr).strip()
        log(f"push 直连失败: {(r.stdout + r.stderr)[-200:]}")
    except Exception as e:
        log(f"push 直连异常: {e}")
    return False, ""


def main():
    if PAUSE.exists():
        log("暂停中（.autopublish-pause 存在），跳过")
        return

    code, out = git("status", "--porcelain")
    if code != 0:
        log(f"git status 失败: {out}")
        return

    changed = [line for line in out.splitlines() if line.strip()]
    if not changed:
        return  # 工作区干净，无需处理

    # 若改动只涉及非文章文件，跳过（避免误提交无关改动）
    md_changed = [l for l in changed if l[3:].endswith(".md") or l[3:].startswith("src/content/blog/")]
    if not md_changed:
        log("有改动但非文章目录，跳过")
        return

    snap = snapshot()
    state = load_state()
    prev = state.get("snapshot", {})

    # 检测文章是否还在变化：等连续两次快照一致才发布（防抖）
    if snap != prev.get("last", {}):
        state["snapshot"] = {"last": snap, "seen": time.time()}
        save_state(state)
        log("检测到文章变动，等待稳定...")
        return

    stable_for = time.time() - state["snapshot"].get("seen", 0)
    if stable_for < 15:  # 稳定 15 秒再推
        return

    # 生成 commit message：优先取最新文章的 title
    msg = ""
    for line in md_changed:
        f = line[3:]
        p = ROOT / f
        if p.exists() and p.suffix == ".md":
            for ln in p.read_text(encoding="utf-8", errors="ignore").splitlines():
                if ln.startswith("title:"):
                    msg = ln.split(":", 1)[1].strip().strip('"')
                    break
        if msg:
            break
    if not msg:
        msg = f"自动发布：{time.strftime('%Y-%m-%d %H:%M')}"

    code, out = git("add", "-A")
    if code != 0:
        log(f"git add 失败: {out}")
        return
    code, out = git("commit", "-m", msg)
    if code != 0:
        if "nothing to commit" in out:
            save_state({"snapshot": {"last": snap, "seen": time.time()}})
            return
        log(f"git commit 失败: {out}")
        return
    log(f"已提交: {msg}")

    ok, out = push()
    if ok:
        log(f"已推送，Actions 将自动部署: {msg}")
        save_state({"snapshot": {"last": snap, "seen": time.time()}})
    else:
        log("推送失败，下次轮询重试（commit 已在本地）")


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        log(f"异常: {type(e).__name__}: {e}")
