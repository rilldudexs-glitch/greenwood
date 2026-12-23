# Quality Assurance

Run a final validation pass before delivering assets.

## Geometry
- No accidental doubles, non-manifold edges, broken normals, or hidden junk geometry.
- Correct transforms, origins, scale, and collection organization.
- No unintended modifiers or unapplied operations that break export.

## Rig and animation
- All intended meshes are bound to the correct armature.
- Weights are normalized and deformation tested.
- Actions have correct names, ranges, frame rate, and loop behavior.
- No obvious clipping, foot sliding, or weapon/hand misalignment.

## Materials and export
- UVs exist and are correctly assigned.
- Textures resolve and use correct color spaces.
- Export re-imports without missing objects, materials, or animations.
- Scale and axis orientation match the target engine.

## Reporting
State what was tested, what passed, and what remains uncertain. Never hide known defects.
