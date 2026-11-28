# CHATMOTOS — paquete inicial de prototipo

Este paquete es un **proyecto inicial de código fuente**, no un APK listo para instalar.
Incluye una app Flutter de prueba y un backend Node.js para crear salas y emitir tokens de LiveKit.

## Arquitectura
- App móvil: Flutter (Android/iOS)
- Audio grupal: LiveKit Cloud (WebRTC)
- Backend: Node.js + Express
- Código de sala: 6 dígitos, válido durante 8 horas (almacenamiento en memoria)

## Antes de usar
1. Crear un proyecto en LiveKit Cloud: https://cloud.livekit.io/
2. Copiar URL, API Key y API Secret.
3. Configurar el backend en un host Node.js (Render o Railway).
4. Configurar la app con la URL pública del backend y la URL WebSocket de LiveKit.
5. Compilar APK desde Flutter.

## Despliegue del backend (Render)
1. Subí la carpeta `backend` a un repositorio GitHub.
2. En Render, crear **New + Web Service** y conectar ese repositorio.
3. Root Directory: `backend`
4. Build Command: `npm install`
5. Start Command: `npm start`
6. Variables de entorno:
   - `LIVEKIT_URL` = URL de LiveKit (wss://...)
   - `LIVEKIT_API_KEY` = API key
   - `LIVEKIT_API_SECRET` = API secret
   - `PORT` = 10000 (Render suele asignarlo automáticamente; el servidor usa `process.env.PORT`)

No subas `.env` ni claves secretas a GitHub.

## Configurar y compilar la app
Instalá Flutter: https://docs.flutter.dev/get-started/install

Desde la carpeta `app`:
```bash
flutter pub get
```

Editá `lib/main.dart` y reemplazá:
- `BACKEND_BASE_URL` por la URL HTTPS de tu backend
- `LIVEKIT_WS_URL` por la URL wss de LiveKit

Para compilar APK:
```bash
flutter build apk --release
```
El APK se genera en:
`app/build/app/outputs/flutter-apk/app-release.apk`

Para instalarlo en tu Android, copiá ese APK al teléfono y abrilo (permitiendo instalar apps de esa fuente). Para distribuir públicamente, usar Google Play Console.

## Estado y limitaciones del prototipo
- No incluye todavía autenticación de usuarios, base de datos persistente, administración avanzada, ni control de turno exclusivo de voz.
- Los códigos se guardan en memoria y se pierden al reiniciar el backend.
- Debe añadirse control de máximo de participantes, protección contra abuso, límites de frecuencia y pruebas de seguridad antes de uso real.
- No está preparado para uso comercial ni para publicar en tiendas sin revisión.
