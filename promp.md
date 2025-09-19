Task:
Build a static page for poc-figma-variables-resolver to show case all the button styles and variants
Build a rails partial for button component from this figma node: https://www.figma.com/design/GRYbdgqc4FVPpxPojcfYiu/Soulix-Design-System?node-id=4370-14125&m=dev
Use this json @figma-variables-resolver.js as the only source of truth for all the styles values. This file  contains the full Figma variables JSON.

Key requirements:
1 . Deeply understand JSON structure, especially How aliassing is written.
How omodes inside a collection affect final value resulution.
2. Implement via tailwindcss
Get all the stylings values form figma varaibels using dynamic resolution
using the @figma-variables-resolver.js file  -- no extra mapping layers, no manual preprocessing.
