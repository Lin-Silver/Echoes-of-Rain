# ModelScope Docker Studio

The Studio hosts the Godot Web export and its NPC API on the same origin. The API calls SenseNova directly. The release container listens on `0.0.0.0:7860`.

## Release package

Export the Godot `Web` preset from an isolated copy with `custom_features="modelscope"`. Place its `index.*` files and the distribution notices in the Studio repository root. Copy this directory's `Dockerfile` to that root, alongside `gateway/package.json`, `gateway/modelscope/{server,budget}.mjs` and the modules imported by `gateway/src/worker.js`. The usual local Web export keeps its original gateway settings.

## Runtime configuration

Set `SENSENOVAAI_API_KEY` and `EOR_SESSION_SECRET` as Studio secrets. Use a random session secret of at least 32 characters. `EOR_STUDIO_ORIGIN` is optional for the original space and must match the game iframe's origin if the space is renamed or copied.

Model calls require the provisioned budget directory on ModelScope's `/mnt/workspace`. To initialize it once, set a random `EOR_BUDGET_SETUP_SECRET` with at least 32 characters and send `POST /ops/initialize-budget` with that secret in `X-EOR-Budget-Setup`. Remove the setup secret and redeploy after initialization. Verify that `/v1/status` is still available after restart. Initialization never removes old slots, and an empty replacement volume starts with AI disabled.

Each dialogue request reserves one persistent slot before contacting SenseNova. `EOR_SENSENOVA_MAX_ATTEMPTS` defaults to 24 requests across runtime processes sharing the provisioned directory. The provider client may retry an overloaded model once within a reserved request. Keep the slot files when redeploying. The game still loads if AI is unavailable.

The browser sends its short lived game session in `X-EOR-Session`. The Node server maps it to the existing internal request contract. The two runtime secrets stay server side.
