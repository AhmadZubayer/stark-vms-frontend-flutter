# StarkVMS Flutter web

Use the Spring Boot backend on the `finalize-1` branch and sign in with its configured administrator account. The default API origin is `http://127.0.0.1:8080`. The frontend origin must be included in the backend's `APP_CORS_ALLOWED_ORIGIN_PATTERNS`.

```powershell
flutter run -d chrome --web-hostname 127.0.0.1 --web-port 4173 --dart-define=API_BASE_URL=http://127.0.0.1:8080
```

Set `API_BASE_URL` to the deployed backend origin when building for deployment. Tokens are held in memory, so a full browser reload requires signing in again. The theme preference is saved locally.

The frontend covers the dashboard, live vehicle tracking, vehicles, driver assignments, vehicle documents and maintenance. Notifications and the admin-management screen are placeholders.

## Verification

Use Flutter 3.44.9. GitHub Actions runs analysis, unit and widget tests, an app integration test with a mocked HTTP backend, and a Docker smoke test on pushes and pull requests.

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
```

## Live vehicle tracking

The Live vehicles page connects to the authenticated Java endpoint at `/api/tracking/stream`. It renders OpenStreetMap tiles and reconnects to the stream after a network interruption. The frontend does not connect to Redis or the simulator directly.

Run against a backend reachable from the development machine:

```sh
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8080
```

For an Android emulator, set `API_BASE_URL=http://10.0.2.2:8080`. For a physical phone, use the development machine's LAN IP. Deployments use the backend's HTTPS origin.

## Deploy to Vercel

Import the frontend repository in Vercel and select the **Container** framework preset. Set `API_BASE_URL` to the HTTPS origin of the deployed backend in each Vercel environment. Add the frontend origins to the backend's `APP_CORS_ALLOWED_ORIGIN_PATTERNS`, then deploy. [Vercel Container runtime](https://vercel.com/docs/functions/runtimes/container)

To verify the same container locally with a backend running on port 8080:

```sh
docker build -t stark-vms-frontend .
docker run --rm -p 4173:80 -e API_BASE_URL=http://127.0.0.1:8080 stark-vms-frontend
```

Open `http://127.0.0.1:4173` in your browser. The container writes the API origin at startup, so the same image can run against different backend environments.
