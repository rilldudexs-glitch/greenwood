# Blender Automation

Use Blender Python for repeatable production tasks.

- Inspect the current scene and Blender version before scripting.
- Prefer deterministic scripts with explicit object, collection, and file paths.
- Make scripts safe to rerun; check whether target objects already exist.
- Avoid destructive operations unless explicitly requested; save backups before bulk edits.
- Log created, changed, skipped, and failed items.
- Validate object counts, names, modifiers, materials, actions, and export files after execution.
- Use Blender's background mode for batch tasks when available.
- Never report success solely because a script finished; inspect the resulting scene or exported artifact.
