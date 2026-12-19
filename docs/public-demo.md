# Temporary public portfolio demo

Cirrus can be previewed from a local Docker installation through Cloudflare Quick Tunnels. This is a temporary showcase, not production hosting: the random URLs change, and the demo is available only while the local computer, Docker stack, and tunnel containers are running. Cloudflare does not guarantee uptime for Quick Tunnels. See the [Quick Tunnels documentation](https://developers.cloudflare.com/cloudflare-one/connections/connect-apps/do-more-with-tunnels/quick-tunnels/).

## Safety model

- Use a separate demo account and team containing only sample resources. Do not use your personal team or credentials.
- The tunnel Compose overlay enables API read-only mode. It permits read requests and session login/refresh/logout only; resource changes are rejected.
- Demo mode hides OAuth and passkey buttons because temporary tunnel URLs are not registered as OAuth callback URLs.
- Never put demo passwords, OAuth secrets, tunnel tokens, or `.env` files in the repository.
- Anyone who receives a demo login can view the sample workspace. Use a unique password and rotate it when the demo is no longer needed.
- A sample app needs its own tunnel URL; do not expose arbitrary local ports.

## Start the dashboard preview

From the project root, start the existing development services with the additional overlay:

```powershell
docker compose -f docker-compose.yml -f docker-compose.tunnel.yml up --build -d
```

Start a temporary tunnel to the dashboard router (the local Traefik container):

```powershell
docker run -d --name cirrus-demo-dashboard-tunnel --network cirrus-network cloudflare/cloudflared:latest tunnel --no-autoupdate --url http://cirrus-traefik-local:80
docker logs cirrus-demo-dashboard-tunnel
```

Open the `https://*.trycloudflare.com` URL printed in the logs. Share the URL and demo-only credentials separately. Do not publish credentials in the repository or its README.

## Stop the preview

```powershell
docker rm -f cirrus-demo-dashboard-tunnel
docker compose -f docker-compose.yml -f docker-compose.tunnel.yml down
```

The second command stops the Cirrus containers but keeps named volumes by default. Do not add `-v` unless you intentionally want to delete local database and storage data.

## App preview

The overlay starts a static Nginx sample site on `cirrus-network`. Create a second tunnel targeting only that container and port:

```powershell
docker run -d --name cirrus-demo-app-tunnel --network cirrus-network cloudflare/cloudflared:latest tunnel --no-autoupdate --url http://cirrus-demo-sample-app:80
docker logs cirrus-demo-app-tunnel
$env:CIRRUS_DEMO_APP_URL = "https://<app-tunnel-host>.trycloudflare.com"
docker compose -f docker-compose.yml -f docker-compose.tunnel.yml up --build -d --no-deps frontend
```

The dashboard project's open link uses that app URL. If the app tunnel is recreated, update the environment variable and rebuild the frontend again. Stop both tunnels with `docker rm -f cirrus-demo-dashboard-tunnel cirrus-demo-app-tunnel` before stopping the Compose stack.
