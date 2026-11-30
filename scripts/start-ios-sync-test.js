const { startSyncServer } = require("../server/sync-server.js");
const path = require("node:path");
const os = require("node:os");
const fs = require("node:fs");
const dir = fs.mkdtempSync(path.join(process.env.RUNNER_TEMP || os.tmpdir(), "horarios-sync-"));
startSyncServer({ port: 3456, syncDataPath: path.join(dir, "sync-data.json") }).catch(err => { console.error(err); process.exit(1); });
