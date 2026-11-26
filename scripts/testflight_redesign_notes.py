#!/usr/bin/env python3
"""Set TestFlight "What to Test" notes for the 1.3.0 redesign (build 6).

Source: docs/ReleaseNotes-v1.3.0.md. Waits for the build to finish processing,
then creates or updates the en-US and zh-Hans notes and reads them back.

Usage: python3 scripts/testflight_redesign_notes.py [--build 5] [--wait 900]
"""

import argparse
import json
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

import jwt

KEY_ID = "PP57R568AX"
ISSUER_ID = "b2a00f88-3a8d-40d0-b148-1f1db92e10b7"
KEY_PATH = Path("/Users/user291981/.appstoreconnect/private_keys/AuthKey_PP57R568AX.p8")
BASE_URL = "https://api.appstoreconnect.apple.com/v1"
APP_ID = "6764199222"  # com.ggsheng.DailyIQ

EN = """A complete visual redesign of DailyIQAI (1.3.0), modelled on VitaMindGo: one grouped, system-native layout, an emerald brand gradient and one dark focus card. Build 6 fixes what the redesign pass found: the Add Task button label, the empty calendar week, the Settings work-days row and a dead Morning briefing switch.

What's new:
- Today: new header with the settings gear, a large energy ring, a real summary row (done / focus minutes / tasks left), and one grouped schedule card with divider rows.
- Focus timer is now the dark hero card: up next task and length, countdown, pause/resume, reset, and session recording.
- Calendar: month card with today highlighted, plus an Upcoming list of the next tasks and their due dates.
- Assistant: suggestion capsules, chat bubbles with an assistant avatar, and a composer that follows the keyboard.
- Insights: weekly score with a completion bar, a 2x2 focus grid, achievement rows and an AI insight card.
- Goals: summary card with average progress and richer goal cards.
- Settings now opens from the gear on Today (five tabs: Today, Calendar, Assistant, Goals, Insights) and is a grouped list with a brand card.
- Add Task is two grouped cards with a primary "Add task" button (its label shows again in build 6). The Pro page uses the new design.
- Build 6: Calendar draws only the weeks the month spans, Settings drops the disabled Morning briefing switch and summarises work days, and the schedule loads once per appearance.

What to test:
1. Add a task, complete it, and check the ring, the Done/Focus/Left row and the schedule card.
2. Start the focus timer, pause/resume, reset, let a short session finish; the minutes should appear in Today and Insights.
3. Switch months in Calendar and check the Upcoming list for a task with a due date.
4. Tap an Assistant suggestion, send a message; the composer should stay above the keyboard.
5. Check Insights and Goals, and create a goal to see its progress bar.
6. Open Add task and confirm the green button reads "+ Add task".
7. Open Settings from the gear, switch Dark/Light/Follow System, toggle haptics, and confirm Version 1.3.0 (6)."""

ZH = """DailyIQAI 1.3.0 全新视觉设计（参照 VitaMindGo 风格）：统一的系统分组式布局、翡翠绿品牌渐变，以及唯一的深色专注卡片。Build 6 修复了复审发现的问题：新建任务按钮文字、日历空白周、设置里的工作日显示，以及一个无效的「晨间简报」开关。

新内容：
- 今日：新页头（齿轮进入设置）、大号能量圆环、真实摘要行（已完成 / 专注分钟 / 剩余任务），以及一张带分隔线的分组日程卡。
- 专注计时器改为深色主卡片：下一个任务与时长、倒计时、暂停/继续、重置，并记录专注会话。
- 日历：月份卡片并高亮今天，另加「即将到来」列表，显示接下来的任务和截止日期。
- 助理：建议胶囊、带头像的对话气泡，输入框会跟随键盘上移。
- 洞察：周评分与完成度进度条、2×2 专注数据方格、成就列表和 AI 洞察卡片。
- 目标：带平均进度的摘要卡和更完整的目标卡片。
- 设置改为从今日页的齿轮打开（共五个标签：今日、日历、助理、目标、洞察），改为带品牌卡的分组列表。
- 新建任务改为两张分组卡片，并加一个主按钮（build 6 起按钮文字正常显示）；Pro 页面也使用新设计。
- Build 6：日历只绘制当月实际跨越的周；设置移除了不可用的「晨间简报」开关并把工作日显示为 Weekdays 等简写；日程每次进入只加载一次。

测试清单：
1. 添加并完成一个任务，检查圆环、已完成/专注/剩余一行以及日程卡是否更新。
2. 启动专注计时器，暂停/继续、重置，让一个短会话跑完，分钟数应出现在今日页和洞察页。
3. 在日历中切换月份，并检查「即将到来」列表里的带截止日期任务。
4. 点一个助理建议并发送消息，输入框应保持在键盘上方。
5. 检查洞察和目标页，新建一个目标看进度条。
6. 打开「新建任务」，确认绿色按钮显示「+ Add task」。
7. 从齿轮打开设置，切换深色/浅色/跟随系统，切换触感，确认版本显示 1.3.0 (6)。"""

REQUIRED_EN = [
    "visual redesign", "VitaMindGo", "energy ring", "Focus timer", "Upcoming",
    "Assistant", "composer", "Insights", "Goals", "Settings", "gear",
    "five tabs", "Add Task", "Pro page", "Build 6", "1.3.0 (6)",
]
REQUIRED_ZH = [
    "全新视觉设计", "VitaMindGo", "能量圆环", "专注计时器", "即将到来",
    "助理", "输入框", "洞察", "目标", "设置", "齿轮",
    "五个标签", "新建任务", "Pro 页面", "Build 6", "1.3.0 (6)",
]


def token():
    now = int(time.time())
    return jwt.encode(
        {"iss": ISSUER_ID, "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
        KEY_PATH.read_text(encoding="utf-8"),
        algorithm="ES256",
        headers={"kid": KEY_ID, "typ": "JWT"},
    )


def call(method, path, payload=None):
    data = None if payload is None else json.dumps(payload).encode()
    req = urllib.request.Request(
        BASE_URL + path,
        data=data,
        method=method,
        headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(req) as response:
            body = response.read().decode()
            return response.status, (json.loads(body) if body else {})
    except urllib.error.HTTPError as error:
        return error.code, {"error": error.read().decode()[:600]}


def find_build(version):
    status, body = call("GET", f"/builds?filter[app]={APP_ID}&filter[version]={version}&limit=10")
    if status != 200:
        raise SystemExit(f"list builds failed [{status}]: {body}")
    if not body["data"]:
        return None
    return max(body["data"], key=lambda b: b["attributes"]["uploadedDate"])


def wait_for_valid(version, seconds):
    deadline = time.time() + seconds
    while True:
        build = find_build(version)
        state = build["attributes"]["processingState"] if build else "NOT UPLOADED YET"
        print(f"[*] build {version} state={state}", flush=True)
        if build and state == "VALID":
            return build
        if time.time() > deadline:
            raise SystemExit(f"build {version} still {state} after waiting")
        time.sleep(30)


def existing(build_id):
    status, body = call("GET", f"/builds/{build_id}/betaBuildLocalizations")
    if status != 200:
        raise SystemExit(f"list localizations failed [{status}]: {body}")
    return {item["attributes"]["locale"]: item for item in body["data"]}


def upsert(build_id, locale, text, current):
    if locale in current:
        item = current[locale]
        # `locale` is immutable: an UPDATE must only carry whatsNew.
        status, body = call(
            "PATCH",
            f"/betaBuildLocalizations/{item['id']}",
            {"data": {"type": "betaBuildLocalizations", "id": item["id"],
                      "attributes": {"whatsNew": text}}},
        )
        action = "updated"
    else:
        status, body = call(
            "POST",
            "/betaBuildLocalizations",
            {
                "data": {
                    "type": "betaBuildLocalizations",
                    "attributes": {"locale": locale, "whatsNew": text},
                    "relationships": {"build": {"data": {"type": "builds", "id": build_id}}},
                }
            },
        )
        action = "created"
    if status >= 400:
        raise SystemExit(f"{action} {locale} failed [{status}]: {body}")
    return action, body["data"]["id"]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--build", default="6")
    parser.add_argument("--wait", type=int, default=900)
    args = parser.parse_args()

    for missing in [m for m in REQUIRED_EN if m not in EN] + [m for m in REQUIRED_ZH if m not in ZH]:
        raise SystemExit(f"release-note item lost from the note text: {missing}")
    for text, label in ((EN, "en-US"), (ZH, "zh-Hans")):
        if len(text) > 4000:
            raise SystemExit(f"{label} note is {len(text)} chars, over the 4000 limit")

    build = wait_for_valid(args.build, args.wait)
    build_id = build["id"]
    print(f"[*] build id={build_id}")

    current = existing(build_id)
    print(f"[*] existing locales: {sorted(current) or 'none'}")

    for locale, text in (("en-US", EN), ("zh-Hans", ZH)):
        action, loc_id = upsert(build_id, locale, text, current)
        print(f"[+] {action} {locale} ({loc_id}), {len(text)} chars")

    status, body = call("GET", f"/builds/{build_id}/betaBuildLocalizations")
    if status != 200:
        raise SystemExit(f"verify failed [{status}]: {body}")
    stored = {item["attributes"]["locale"]: (item["attributes"].get("whatsNew") or "") for item in body["data"]}
    for locale, text in (("en-US", EN), ("zh-Hans", ZH)):
        if stored.get(locale) != text:
            raise SystemExit(f"read-back mismatch for {locale}")
    print("[+] verified: both locales match the submitted text")
    return 0


if __name__ == "__main__":
    sys.exit(main())
