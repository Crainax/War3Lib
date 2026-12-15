# 设计图标或核对美术、提交范围

## Image Guidelines

- Keep the subject large and readable at 64x64.
- Avoid text, tiny UI marks, and overly thin silhouettes.
- Leave some edge margin so the Warcraft frame does not cover the subject.
- Use strong value contrast and a clear color identity.
- For monster skill icons, prefer stylized fantasy game art over plain flat symbols unless the user specifically asks for very flat icons.

## Commit Hygiene

When the user asks to commit but excludes binary icons, do not stage `.blp` files. Otherwise stage only the requested `BTN*.blp` and `DISBTN*.blp` files plus the table rows that reference them.
