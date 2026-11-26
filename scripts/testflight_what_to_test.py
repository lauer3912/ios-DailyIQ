#!/usr/bin/env python3
"""Add TestFlight "What to Test" notes (zh-Hans + en-US) to a DailyIQ build.

Source of the text: docs/ReleaseNotes-v1.2.0.md (What's new, Fixed earlier in
this cycle, What to test, Build 4 changes). Re-runnable: an existing
betaBuildLocalization for the same build and locale is updated instead of
duplicated.

Usage: python3 scripts/testflight_what_to_test.py [--build 4]
"""

import argparse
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

EN = """Build 4 has no functional changes for testers:
- Removed unused freemium code (a hard-coded guest token and a placeholder API key) and the screen that used it.
- Added PrivacyInfo.xcprivacy to the app and the widget extension.
- Same 1.2.0 features as build 3.

What's new in 1.2.0:
- The focus timer is now real: it shows the next task on your schedule and its length, counts down, pauses and resumes, and records the minutes you focused.
- Today summary: a line under the focus card shows how many tasks are done today and how many minutes you focused.
- Insights use real data: focus minutes, weekly focus hours and peak hour now come from recorded focus sessions instead of being hard-coded to zero.
- No more demo tasks: the Today screen used to inject seven fake tasks that could never be completed; it now shows your real schedule and a proper empty state.
- Clearer Pro screen: the upgrade screen is an "Included in Pro" page that matches the App Store listing ($9.99 one-time, no subscriptions or credits), with no dead purchase buttons.
- Settings: the Pro row is renamed and an app version row was added.

Fixed earlier in this cycle:
- completedAt is read back from the database, so completion counts and streaks work.
- settings and statistics tables are created, so preferences persist.
- Deferring a task keeps it pending (it returns on its new due date instead of disappearing).
- The tasks table now has one schema shared by TaskService and DataService, with a migration for existing installs.

What to test:
1. Add a task, complete it, check "1 of 1 done" and the Insights numbers.
2. Start the focus timer, let it finish (or set a short task) and confirm the minutes appear in Today and Insights.
3. Defer a task and confirm it is gone from today but still pending.
4. Toggle settings, quit and relaunch: values should stick.
5. Open Settings -> Pro and check the copy and version row."""

ZH = """Build 4 对测试者没有功能变化：
- 移除了未使用的 freemium 代码（硬编码的访客令牌和占位 API Key）以及使用它的页面。
- 为 App 和 Widget 扩展添加了 PrivacyInfo.xcprivacy。
- 与 build 3 相同的 1.2.0 功能。

1.2.0 的新内容：
- 专注计时器真正可用：显示日程中的下一个任务及其时长，支持倒计时、暂停/继续，并记录你专注的分钟数。
- 今日摘要：专注卡片下方会显示今天完成了多少任务、专注了多少分钟。
- 洞察使用真实数据：专注分钟、每周专注时长和高峰时段现在都来自已记录的专注会话，不再是写死的 0。
- 不再有演示任务：今日页过去会注入七个永远无法完成的假任务，现在显示你的真实日程和正确的空状态。
- Pro 页面更清晰：升级页改为与 App Store 商品页一致的「Included in Pro」说明页（$9.99 一次性买断，无订阅、无积分），不再有无效的购买按钮。
- 设置：Pro 入口已改名，并新增了 App 版本行。

本轮早前修复的问题：
- completedAt 现在会从数据库读回，完成计数和连续天数因此正常。
- 会创建 settings 和 statistics 表，偏好设置可以持久保存。
- 推迟任务后它仍保持 pending，会在新的截止日重新出现，而不是消失。
- tasks 表由 TaskService 和 DataService 共用同一套 schema，并为已有安装提供迁移。

测试清单：
1. 添加一个任务并完成它，确认今日页显示「1 of 1 done」，且洞察页数字随之更新。
2. 启动专注计时器，让它跑完（或用一个时长短的任务），确认分钟数出现在今日页和洞察页。
3. 推迟一个任务，确认它从今日消失但仍处于 pending。
4. 切换设置项，退出并重新打开 App，确认设置仍然保留。
5. 打开「设置 -> Pro」，检查文案和版本行。"""

# Every distinct item of the release note must survive in both notes.
REQUIRED_EN = [
    "hard-coded guest token",
    "placeholder API key",
    "PrivacyInfo.xcprivacy",
    "focus timer is now real",
    "Today summary",
    "Insights use real data",
    "No more demo tasks",
    "Clearer Pro screen",
    "app version row",
    "completedAt is read back",
    "settings and statistics tables",
    "Deferring a task keeps it pending",
    "one schema shared by TaskService and DataService",
    '1 of 1 done',
    "still pending",
    "values should stick",
    "Settings -> Pro",
]
REQUIRED_ZH = [
    "硬编码的访客令牌",
    "占位 API Key",
    "PrivacyInfo.xcprivacy",
    "专注计时器真正可用",
    "今日摘要",
    "洞察使用真实数据",
    "不再有演示任务",
    "Pro 页面更清晰",
    "App 版本行",
    "completedAt 现在会从数据库读回",
    "settings 和 statistics 表",
    "仍保持 pending",
    "共用同一套 schema",
    "1 of 1 done",
    "仍处于 pending",
    "设置仍然保留",
    "设置 -> Pro",
]


def token():
    now = int(time.time())
    return jwt.encode(
        {
            "iss": ISSUER_ID,
            "iat": now,
            "exp": now + 900,
            "aud": "appstoreconnect-v1",
        },
        KEY_PATH.read_text(encoding="utf-8"),
        algorithm="ES256",
        headers={"kid": KEY_ID, "typ": "JWT"},
    )


def call(method, path, payload=None):
    data = None if payload is None else __import__("json").dumps(payload).encode()
    req = urllib.request.Request(
        BASE_URL + path,
        data=data,
        method=method,
        headers={
            "Authorization": "Bearer " + token(),
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(req) as response:
            body = response.read().decode()
            return response.status, (__import__("json").loads(body) if body else {})
    except urllib.error.HTTPError as error:
        return error.code, {"error": error.read().decode()[:600]}


def find_build(version):
    status, body = call(
        "GET", f"/builds?filter[app]={APP_ID}&filter[version]={version}&limit=10"
    )
    if status != 200:
        raise SystemExit(f"list builds failed [{status}]: {body}")
    valid = [
        b for b in body["data"] if b["attributes"]["processingState"] in ("VALID", "PROCESSING")
    ]
    if not valid:
        raise SystemExit(f"no build {version} found: {body}")
    return max(valid, key=lambda b: b["attributes"]["uploadedDate"])


def existing_localizations(build_id):
    status, body = call("GET", f"/builds/{build_id}/betaBuildLocalizations")
    if status != 200:
        raise SystemExit(f"list beta localizations failed [{status}]: {body}")
    return {item["attributes"]["locale"]: item for item in body["data"]}


def upsert(build_id, locale, text, current):
    attributes = {"locale": locale, "whatsNew": text}
    if locale in current:
        item = current[locale]
        status, body = call(
            "PATCH",
            f"/betaBuildLocalizations/{item['id']}",
            {"data": {"type": "betaBuildLocalizations", "id": item["id"], "attributes": attributes}},
        )
        action = "updated"
    else:
        status, body = call(
            "POST",
            "/betaBuildLocalizations",
            {
                "data": {
                    "type": "betaBuildLocalizations",
                    "attributes": attributes,
                    "relationships": {"build": {"data": {"type": "builds", "id": build_id}}},
                }
            },
        )
        action = "created"
    if status >= 400:
        raise SystemExit(f"{action} {locale} failed [{status}]: {body}")
    return action, body["data"]["id"]


def verify(build_id, expected):
    status, body = call("GET", f"/builds/{build_id}/betaBuildLocalizations")
    if status != 200:
        raise SystemExit(f"verify failed [{status}]: {body}")
    stored = {item["attributes"]["locale"]: item["attributes"].get("whatsNew") or "" for item in body["data"]}
    ok = True
    for locale, text in expected.items():
        if stored.get(locale) != text:
            ok = False
            print(f"[!] {locale} does not match what was submitted")
    return stored, ok


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--build", default="4")
    args = parser.parse_args()

    for missing in [m for m in REQUIRED_EN if m not in EN] + [m for m in REQUIRED_ZH if m not in ZH]:
        raise SystemExit(f"release-note item lost from the note text: {missing}")
    for text, label in ((EN, "en-US"), (ZH, "zh-Hans")):
        if len(text) > 4000:
            raise SystemExit(f"{label} note is {len(text)} chars, over the 4000 limit")

    build = find_build(args.build)
    build_id = build["id"]
    print(f"[*] build {build['attributes']['version']} id={build_id} state={build['attributes']['processingState']}")

    current = existing_localizations(build_id)
    print(f"[*] existing locales: {sorted(current) or 'none'}")

    for locale, text in (("en-US", EN), ("zh-Hans", ZH)):
        action, loc_id = upsert(build_id, locale, text, current)
        print(f"[+] {action} {locale} ({loc_id}), {len(text)} chars")

    stored, ok = verify(build_id, {"en-US": EN, "zh-Hans": ZH})
    print(f"[*] read back locales: {sorted(stored)}")
    if not ok:
        raise SystemExit("read-back mismatch")
    print("[+] verified: both locales match the submitted text")
    return 0


if __name__ == "__main__":
    sys.exit(main())
