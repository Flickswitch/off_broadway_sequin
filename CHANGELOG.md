# Changelog

## 0.2.0

First version published to the Flickswitch private hex repository. Versioned
0.2.0 rather than 0.1.x so it can never collide with an upstream release: the
code here diverges from upstream 0.1.3, and same-number-different-code would
resolve silently if a consumer dropped `repo: "flickswitch"`.

Changes against upstream 0.1.3:

- `OffBroadwaySequin.Producer` schedules a retry when the Sequin API returns no
  messages. Upstream emits nothing and schedules nothing, so once the stream
  empties, outstanding demand is never retried and the pipeline stalls until
  something else triggers `handle_demand/2`. Interval is configurable via
  `:receive_interval` (default 5000ms).
- `prepare_for_draining/1` marks the producer as draining and stops fetching, so
  a shutting-down node does not pull messages it will not process.
- Demand is chunked to 1000 messages per API call (the Sequin receive limit) and
  stops early on a short read, instead of passing raw Broadway demand through.
- Adds an `OffBroadwaySequin` module with library-level documentation.

Upstream has had no commits since 2024-11-09, so none of the above is available
from hex.pm.
