const START = "      - name: Start isolated sync server\n        run: |\n          nohup node scripts/start-ios-sync-server.js > \"$RUNNER_TEMP/horarios-sync.log\" 2>&1 &\n          for i in {1..30}; do\n            if curl -fsS http://127.0.0.1:3456/api/info >/dev/null; then break; fi\n            sleep 1\n          done\n          curl -fsS http://127.0.0.1:3456/api/info\n          curl -fsS -X POST http://127.0.0.1:3456/api/sync \\\n            -H 'Content-Type: application/json' \\\n            -d '{\"estadosAlumno\":{\"2\":\"aprobado\"},\"cursosSeleccionados\":{},\"cursosEditados\":{},\"ordenCursosSeleccionados\":[],\"source\":\"pc\"}'\n";
const VERIFY = "      - name: Verify iOS sync round trip\n        run: |\n          curl -fsS http://127.0.0.1:3456/api/sync | node -e '\n            let raw = \"\";\n            process.stdin.on(\"data\", chunk => raw += chunk);\n            process.stdin.on(\"end\", () => {\n              const assert = require(\"node:assert/strict\");\n              const data = JSON.parse(raw);\n              assert.equal(data.ok, true);\n              assert.equal(data.source, \"mobile\");\n              assert.equal(data.estadosAlumno[\"2\"], \"regular\");\n              console.log(\"PASS: iOS downloaded PC data and uploaded the modified state\");\n            });'\n      - name: Print sync server diagnostics\n        if: always()\n        run: |\n          if [ -f \"$RUNNER_TEMP/horarios-sync.log\" ]; then cat \"$RUNNER_TEMP/horarios-sync.log\"; fi\n";
const fs = require('node:fs');
const file = '.github/workflows/ios-build.yml';
let text = fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n');
const insert = (marker, content) => {
  if (!text.includes(marker)) throw new Error('No se encontró: ' + marker);
  text = text.replace(marker, content + marker);
};
if (!text.includes('name: Start isolated sync server')) insert('      - name: Run iOS UI tests', START);
if (!text.includes('name: Verify iOS sync round trip')) insert('      - name: Upload UI test results', VERIFY);
text = text.replace(/(timeout-minutes: )35\b/, (_, p) => p + '45');
text = text.replace(/(name: Run iOS UI tests\n\s+timeout-minutes: )15\b/, (_, p) => p + '25');
fs.writeFileSync(file, text);
console.log('Workflow actualizado');
