# Game Asset Optimization

Optimize assets for the actual target hardware and camera.

- Ask for target platform, engine, camera distance, and performance budget when absent.
- Reduce geometry where it does not affect silhouette or deformation.
- Reuse materials and textures; avoid needless material slots.
- Use texture atlases or shared texture sets when beneficial.
- Keep rigs compact and remove unused bones from export.
- Use LODs only where they improve real gameplay performance.
- Consider transparent materials, foliage, shadows, and overdraw expensive on mobile.
- Preserve visual readability; do not optimize blindly by deleting important silhouette features.
- Profile in the target engine instead of assuming Blender viewport performance predicts runtime performance.
