# Registro de Terrain3D

- **Herramienta:** Terrain3D
- **Versión:** 1.1.0 stable
- **Autor:** Cory Petkovsek, Roope Palmroos y colaboradores
- **Origen:** https://github.com/TokisanGames/Terrain3D/releases/tag/v1.1.0-stable
- **Licencia:** MIT (ver `LICENSE.txt`)
- **Fecha de instalación:** 2026-11-19
- **Uso:** spike de F1.1 y, si se aprueba, terreno de la región.

## Binarios incluidos

Se conservan Linux, Windows y macOS. Se retiraron los binarios de Android, iOS y Web porque el proyecto no los usa en esta fase. La lista de plataformas se puede restaurar desde el ZIP original.

## Estado

Instalado para el spike. **No es una adopción definitiva**: la decisión depende de la medición del sector real, el blockout, el navmesh y el presupuesto de rendimiento de [docs/08](../../docs/08_entorno_y_rendimiento.md).

## Obra derivada

`shared_assets/materials/terreno_regional.gdshader` (2026-12-26) es una versión reducida del sombreador que genera Terrain3D 1.1. Conserva su licencia MIT y la autoría original; la simplificación es del proyecto. Se activa como `shader_override` en `region_terrain.gd`.
