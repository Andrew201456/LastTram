# Last Tram • Line 07

A desktop-browser build of the original Godot 4.8 survival FPS set in Nový Most.

## Deployment

Cloudflare Workers Static Assets serves `public/` with the included Wrangler configuration. Cloudflare Pages can use the same directory as build output without a build command. For local preview, run `python -m http.server 8080 --directory public` and visit http://localhost:8080. The game needs HTTP(S), WebAssembly and WebGL 2.

## Controls

Choose NEW SURVIVAL to enter Wave 1. WASD to move, mouse to look, left and right buttons to fire and aim, R to reload, I to inspect, E to interact, H to heal, M for map and Esc to pause. Keep fighting, or recover the two traction fuses to power the tram. Progress stays in this browser.

The browser release uses the Compatibility renderer. The separate desktop version uses Forward+. Asset and engine notices ship with the game.
