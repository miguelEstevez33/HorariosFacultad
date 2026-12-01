# Horarios ISI en la web

La versión pública se genera como sitio estático, sin instalación en iPhone y sin desplegar nada automáticamente. Las plataformas nativas conservan su código y workflow.

## Preparación (Windows, Git Bash)

```sh
npm install -D @playwright/test
npx playwright install webkit chromium
npm test
npm run web:test
```

El primer comando actualiza package.json y package-lock.json. Versionar ambos. Playwright ejecuta cuatro casos en dos perfiles: WebKit con emulación iPhone 13 y Chromium escritorio. No equivale a Safari en un iPhone físico.

## Vista previa

```sh
npm run web:preview
```

Abrir http://127.0.0.1:4173/. Para probar desde Safari en un iPhone en la misma red privada:

```sh
npm run web:build
WEB_HOST=0.0.0.0 npm run web:serve
```

Consultar la IPv4 de la PC con `ipconfig` y abrir `http://IP_DE_LA_PC:4173/` en Safari. Si es necesario, permitir Node.js en el firewall únicamente en redes privadas. Detener el servidor con Ctrl+C. El servidor de vista previa no es un servidor de producción.

## Futuro despliegue (no realizado)

- Ejecutar `npm run web:build` y publicar exclusivamente `dist/web/` en un alojamiento estático HTTPS. No publicar la raíz del repositorio ni el servidor local de sincronización.
- El sitio conserva sus estados, horarios y preferencias mediante localStorage de cada navegador. Si se borran los datos del sitio, pueden perderse. Cambiar de origen o dispositivo no transfiere los datos.
- La sincronización PC/celular original permanece en las versiones existentes. En la compilación web pública se desactiva explícitamente, ya que la API actual usa un único archivo compartido, CORS abierto y carece de autenticación. Para sincronizar usuarios por Internet será necesario implementar autenticación, autorización y almacenamiento aislado por usuario, además de HTTPS. No exponer esa API a Internet.
- Antes de publicar, revisar los horarios vigentes, validar los casos de Playwright y comprobar la navegación, persistencia y descarga PNG en Safari real. La tipografía externa Google Fonts se conserva; si se requiere independencia de terceros, alojarla localmente o usar fuentes del sistema.
- El workflow Web compatibility solo ejecuta pruebas y guarda artefactos. No publica el sitio.
