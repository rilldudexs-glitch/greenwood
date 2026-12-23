---
name: blender-production
description: End-to-end Blender 3D production for game-ready characters, rigs, animation, clothing, equipment, environments, materials, and Godot export.
---

# Blender Production Skill

Use this skill when creating, editing, validating, or exporting Blender assets for games.

## Workflow
1. Inspect the existing project, Blender version, target engine, platform, and asset conventions before changing anything.
2. Break the request into deliverables: source .blend, textures, animation actions, and engine exports.
3. Plan scale, axes, naming, topology, rig structure, materials, and performance budget before modeling.
4. Build non-destructively where practical; keep source meshes and modifiers editable.
5. Validate geometry, transforms, UVs, materials, weights, animation, and export settings.
6. Export only requested formats. Preserve the editable .blend source.
7. Re-import exports into a clean scene or target engine and check for missing data.

## Game-ready defaults
- Apply consistent real-world scale; document the chosen unit convention.
- Use clean names and organized collections.
- Prefer efficient topology and reusable materials.
- Keep polygon count, texture resolution, material slots, and bone count appropriate for the target device.
- Avoid unsupported shader nodes and unnecessary modifiers in engine exports.
- Never claim an asset is rigged, animated, or engine-ready until verified.

## Deliverable checklist
- Editable .blend source.
- Correctly named objects, collections, materials, and actions.
- UVs and packed/external textures as appropriate.
- Rig and weights tested in deformation poses.
- Animation actions tested at intended frame rate.
- GLB/GLTF or FBX export tested in the target engine.
- Short report of known limitations and validation performed.

## Specialized workflows
Read the relevant files in skills/: character-modeling, rigging-skinning, animation, clothing-equipment, environment-props, materials-uv, blender-automation, game-optimization, godot-export, and quality-assurance.
