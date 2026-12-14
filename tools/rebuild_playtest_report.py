"""Summarize local Kana Run playtest JSON without mixing in automated results."""

import argparse
import json
from pathlib import Path


def counts(answers):
    return sum(bool(a["ok"]) for a in answers), len(answers)


def summarize(report):
    if report.get("schema") != 1:
        raise ValueError("Unsupported playtest schema")
    runs = report["attempts"]
    first = next((a for a in runs if a["route"] == 0), None)
    if first is None:
        return {"session": report["session"], "first_route_started": False}
    first_idx = runs.index(first)
    retry = next((a for a in runs[first_idx + 1:] if a["route"] == 0), None)
    answers = first["answers"]
    mistakes = sorted({a["kana"] for a in answers if not a["ok"] and not a["review"]})
    familiar = [a for a in answers if not a["guide"] and not a["review"]]
    retry_answers = [] if retry is None else [
        a for a in retry["answers"] if not a["guide"] and not a["review"]
    ]
    return {
        "session": report["session"],
        "first_route_started": True,
        "completed": first["completed"],
        "active_s": first["active_s"],
        "wall_s": first["wall_s"],
        "seconds_to_duo": first["first_duo_s"],
        "first_duo_hits_total": counts([a for a in answers if a["mode"] == "duo_first"]),
        "second_duo_hits_total": counts([a for a in answers if a["mode"] == "duo_second"]),
        "second_duo_replays": sum(a["replays"] for a in answers if a["mode"] == "duo_second"),
        "wrong_kana_recovery_hits_total": counts([a for a in answers if a["review"]]),
        "first_action_at_result": first["next_action"],
        "replayed_first_route": retry is not None,
        "retry_completed": retry["completed"] if retry is not None else None,
        "prior_mistakes_on_unassisted_gates": {
            kana: {
                "first_hits_total": counts([a for a in familiar if a["kana"] == kana]),
                "retry_hits_total": counts([a for a in retry_answers if a["kana"] == kana]),
            }
            for kana in mistakes
        },
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reports", nargs="+", type=Path)
    args = parser.parse_args()
    summaries = []
    seen = set()
    for path in args.reports:
        summary = summarize(json.loads(path.read_text(encoding="utf-8")))
        if summary["session"] in seen:
            parser.error(f"{path}: a session was supplied twice; use the latest export")
        seen.add(summary["session"])
        summaries.append(summary)
    print(json.dumps(summaries, ensure_ascii=False, indent=2))
