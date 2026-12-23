# Rigging and Skinning

Build a stable skeleton and reliable deformation weights.

- Define a hierarchy before creating bones: root, hips, spine, chest, neck, head, limbs, hands, and optional facial/gear bones.
- Use clear names and consistent left/right suffixes.
- Keep deform bones distinct from control bones when using a control rig.
- Set bone roll consistently and verify local axes.
- Bind with automatic weights only as a starting point; inspect and correct weights manually.
- Use weight normalization and remove stray influences.
- Test extreme but plausible poses: arms raised, crouch, stride, twist, and weapon hold.
- Check shoulder, elbow, hip, knee, wrist, and clothing intersections.
- Ensure exported deform skeleton has no unwanted helper controls or constraints.
- Do not describe a mesh as fully rigged until deformation tests pass.
