# Godot Export

Prepare Blender assets for Godot using GLB/GLTF unless the project requires another format.

- Confirm Godot version, renderer, import settings, scale, and forward/up axis conventions.
- Apply object transforms and verify origins before export.
- Export only required meshes, armatures, materials, and animation actions.
- Avoid unsupported Blender-only shader features.
- Use clear action names and verify animation import settings.
- Check skeleton hierarchy, bone names, skin weights, material assignments, and texture paths.
- Import into a test scene and verify scale, orientation, animation playback, and collisions.
- Keep the .blend source alongside the exported asset when project conventions allow.
- Document any manual Godot import settings needed.
