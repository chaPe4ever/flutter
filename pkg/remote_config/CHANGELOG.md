## 1.1.0

#### What's new:

* `AppMaintenanceModel` reads optional `message` (per-language map), `until`, `announceFrom` and `startsAt` from `app_maintenance`. Instants must carry a zone (`Z` or an offset); a missing zone, a malformed value or an out-of-range component reads as `null`. A value with only `isActive` parses as before.
* `messageFor(languageCode)` falls back to `en`; `isAnnouncedAt(now)` is true while inactive and `announceFrom <= now < startsAt`; `expectedDuration` is `until - startsAt`.
* `isActive` is `true` only for the JSON boolean `true`, as on the server; any other value reads as inactive instead of throwing.

## 1.0.0

#### What's new:

* First version
