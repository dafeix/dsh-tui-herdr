# dsh-tui-herdr

Patch for [`@deepseek-harness-tui/dsh-tui`](https://github.com/ccch1mneyyy/dsh-TUI) 0.20.2 (`dst`) that makes it behave like a native agent inside [Herdr](https://herdr.dev).

Stock dsh-tui already reports `idle` / `working` / `blocked` to Herdr. It does not reach you when a task finishes or needs input, because its own notifications are OSC sequences written into Herdr's nested pty and focus reporting stays `unknown` there.

## What the patch changes

| File | Change |
|---|---|
| `lib/types/herdr.js` | Reports the session id and a resume command (`dst --resume <id>`, or `dst --backend <id> --resume <id>`) via `pane report-agent-session`, and the session title via `pane report-metadata`. Adds `notify()`, which runs `herdr notification show --sound done` unless this pane is the one Herdr has focused. |
| `lib/types/herdr.d.ts` | Types for the above. |
| `lib/types/dsh-adapter/plugin.js` | Under Herdr, task completion, approvals, questions and plan reviews go through `herdr.notify` instead of the terminal notifier. Outside Herdr nothing changes. |

The existing `taskNotifications` setting still applies: `unfocused` notifies when the pane is not Herdr's focused pane, `always` always notifies, `off` disables.

## Use

```sh
./apply.sh            # npm-global install and every ~/.dsh/profiles/*/ copy
./apply.sh --revert
./apply.sh /path/to/@deepseek-harness-tui/dsh-tui
```

Restart `dst` afterwards. `dst update` or `npm i -g` overwrites the patch; run `./apply.sh` again. The patch applies only to stock 0.20.2 (checked against `npm pack @deepseek-harness-tui/dsh-tui@0.20.2`).

## Verified

- Fake `run` tests for the report queue (ordering of `--seq` before `--`) and for `notify` (focused, unfocused, `always`, answered-meanwhile).
- Real Herdr: `report-agent`, `report-agent-session`, `report-metadata` accepted; in a live dst pane, completion and `ask_user_question` each produced a `notification.show` in Herdr's server log.

Not verified: the approval notification in a live dst (the test session ran in full-access mode), automatic resume after a Herdr restart, and cleanup after SIGKILL.

## License

The patch modifies MIT-licensed code by chimney; see the upstream repository.
