const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname, '..');
const out = path.join(root, 'dist', 'web');
fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(out, { recursive: true });
fs.cpSync(path.join(root, 'app', 'src'), path.join(out, 'src'), { recursive: true });
let html = fs.readFileSync(path.join(root, 'app', 'index.html'), 'utf8');
// En la web pública no hay un servidor personal compartido.
// Mantener el modal en el código fuente para las versiones locales/nativas.
html = html.replace(/<button\b[^>]*\bid="btn-open-sync"[^>]*>[\s\S]*?<\/button>/, '');
html = html.replace(/<script src="src\/components\/SyncModal\.js"><\/script>/,
  '<script>window.App.components.SyncModal = { bindEvents: function () {} };</script>');
if (html.includes('id="btn-open-sync"') || html.includes('src="src/components/SyncModal.js"')) throw new Error('No se pudo desactivar sincronización pública');
fs.writeFileSync(path.join(out, 'index.html'), html);
console.log('Web generada en dist/web (sin API ni sincronización compartida).');
