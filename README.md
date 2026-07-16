# Finite Element Investigation of Heat Dissipation in a 3D Printed Unmanned Aerial Vehicle Frame

Steady-state thermal finite element analysis (FEA) of a 3D-printed quadcopter frame, quantifying how **filament material**, **infill pattern**, and **infill density** affect heat dissipation away from the motor mounts under flight-like convective cooling.

<p align="center">
  <img src="images/Temperature_Distribution.png" alt="Steady-state temperature distribution on the UAV frame" width="720"/>
</p>

<p align="center"><em>Figure 1. Steady-state temperature field for PETG honeycomb at 80% infill (motors at 50 °C; ambient 25 °C).</em></p>

---

## Abstract

Additive manufacturing enables rapid prototyping of UAV airframes, but FDM polymers are poor thermal conductors and their effective conductivity depends strongly on print parameters. This project models a plate-style quadcopter frame in MATLAB’s PDE Toolbox, assigns orthotropic thermal conductivities drawn from published FDM data, and solves the steady heat equation with Dirichlet heating at the four motor mounts and forced convection from propeller wash on the remaining surfaces. Across 21 material–pattern–density configurations, heat is confined near the motors; the best-performing layout (**ABS grid, 40% infill**) reaches near-ambient temperature within **8.7 mm**, while solid high-conductivity prints retain heat farther along the arms.

---

## Motivation

Brushless motors dump heat into the frame at the arm tips. In a 3D-printed polymer structure that heat can:

- Soften local material near glass-transition temperatures  
- Degrade dimensional accuracy of motor mounts  
- Couple thermally into electronics in the central bay  

Designers often choose filament and infill for strength or weight alone. This study isolates the **thermal** consequences of those choices so material selection can account for heat spreading under flight conditions.

---

## Geometry and Model Setup

| Item | Detail |
|------|--------|
| Frame | X-configuration quadcopter plate (`DroneFrame_M.step`) |
| Physics | Steady-state heat conduction (`createpde("thermal","steadystate")`) |
| Mesh | Tetrahedral FE mesh, maximum element size \(H_{\max} = 2\,\mathrm{mm}\) |
| Toolchain | MATLAB R2026a · Partial Differential Equation Toolbox |

Motor-mount faces (**F1–F4**) were identified from the imported STEP geometry and used as Dirichlet boundaries:

<p align="center">
  <img src="images/Geometry_FaceLabels.png" alt="CAD geometry with face labels for motor mounts" width="720"/>
</p>

<p align="center"><em>Figure 2. Imported frame geometry with face IDs; F1–F4 are the motor-mount surfaces.</em></p>

### Boundary conditions

| Region | Condition | Values |
|--------|-----------|--------|
| Motor mounts (F1–F4) | Fixed temperature (Dirichlet) | \(T = 50\,^\circ\mathrm{C}\) |
| All other exterior faces | Forced convection (Robin) | \(h = 50\,\mathrm{W/(m^2\cdot K)}\), \(T_\infty = 25\,^\circ\mathrm{C}\) |

The convection coefficient represents enhanced cooling from propeller wash during hover/flight.

### Material model (orthotropic FDM)

Effective through-thickness conductivities \(k_z\) are taken from Tychanicz-Kwiecień, Grosicki, and Markowicz (*Materials*, 2025) for PLA, PETG, and ABS at ~50 °C, spanning honeycomb and grid infills at 40 / 60 / 80% and solid 100% prints. Because FDM conducts heat more readily in the print plane than across layers, in-plane components are scaled as:

\[
k_x = k_y = 1.3\,k_z
\]

and passed to the solver as an orthotropic conductivity vector \([k_x,\,k_y,\,k_z]^\top\).

Default case in `main.m`: **PETG · honeycomb · 80%** → \(k_x = k_y = 0.240\), \(k_z = 0.185\,\mathrm{W/(m\cdot K)}\).

---

## Key Results

### Temperature field

For the default PETG honeycomb 80% case, the solved field ranges from **50 °C** at the mounts to **25 °C** over most of the central plate. Heat decays rapidly along each arm; the electronics bay remains essentially at ambient under these boundary conditions (Figure 1).

### Comparative study (21 configurations)

Performance is summarized by **thermal dissipation distance**: the distance from a motor mount along the structure at which temperature falls to **25.1 °C**. Shorter distances indicate more localized heating and less thermal penetration into the frame.

<p align="center">
  <img src="images/Thermal_Variability.png" alt="Global variability of thermal dissipation across all configurations" width="780"/>
</p>

<p align="center"><em>Figure 3. Thermal dissipation distance to 25.1 °C for all material / pattern / density combinations. The green band marks the optimal zone (&lt; 9.5 mm).</em></p>

| Rank | Configuration | Distance to 25.1 °C |
|------|---------------|---------------------|
| Best | ABS · grid · 40% | **8.7 mm** |
| … | ABS · honeycomb · 40% | 8.9 mm |
| … | ABS · grid · 60% / PETG · grid · 40% | 9.0 mm |
| Worst | PETG · solid · 100% | **11.4 mm** |

**Observed trends**

1. **Lower infill density** shortens the dissipation distance — less solid polymer means less conductive path into the arm.  
2. **ABS** configurations dominate the optimal zone, consistent with its lower base \(k_z\) relative to PLA and PETG.  
3. **Solid 100%** prints (highest conductivity) retain heat farthest from the mounts.  
4. Grid and honeycomb at the same density are close; pattern matters less than density and polymer choice in this metric.

---

## Repository Contents

```
drone_thermal_analysis/
├── main.m                 # Steady-state thermal FEA script
├── DroneFrame_M.step        # UAV frame CAD geometry
├── images/
│   ├── Temperature_Distribution.png
│   ├── Geometry_FaceLabels.png
│   └── Thermal_Variability.png
└── README.md
```

---

## Requirements

- [MATLAB](https://www.mathworks.com/products/matlab.html) (tested with R2026a)
- [Partial Differential Equation Toolbox](https://www.mathworks.com/products/pde.html)

---

## How to Run

1. Clone the repository and open MATLAB in the project root (the folder that contains `main.m` and `DroneFrame_M.step`).
2. Optionally edit the material selectors near the top of `main.m`:

   ```matlab
   selectedMaterial = 'PETG';      % 'PLA' | 'PETG' | 'ABS'
   selectedPattern  = 'honeycomb'; % 'honeycomb' | 'grid' | 'solid' (use density 100 for solid)
   selectedDensity  = 80;          % 40 | 60 | 80 | 100
   ```

3. Run the script:

   ```matlab
   main
   ```

4. The script prints the assigned conductivity tensor, plots face labels (Figure 1), and plots the temperature solution (Figure 2). On a typical workstation the solve completes on the order of one minute.

To reproduce the comparative chart (Figure 3), sweep the three selectors over the database combinations in `fdmDatabase` and record the dissipation distance for each case.

---

## Governing Problem (brief)

Inside the frame domain \(\Omega\):

\[
\nabla \cdot \bigl(\mathbf{k}\,\nabla T\bigr) = 0
\]

with orthotropic \(\mathbf{k} = \mathrm{diag}(k_x,k_y,k_z)\), \(T = T_{\mathrm{motor}}\) on mount faces, and

\[
-\mathbf{n}\cdot(\mathbf{k}\,\nabla T) = h\bigl(T - T_\infty\bigr)
\]

on the remaining exterior surfaces.

---

## Limitations

- Steady-state only; transient climb-outs or duty cycles are not modeled.  
- Homogenized orthotropic \(k\) replaces explicit lattice geometry of the infill.  
- Motor heat is idealized as a fixed mount temperature rather than a power-loss flux.  
- Convection uses a uniform \(h\); real prop wash is spatially nonuniform.

---

## References

1. Tychanicz-Kwiecień, M.; Grosicki, S.; Markowicz, M. Experimental Investigation of Thermal Conductivity of Selected 3D-Printed Materials. *Materials* **2025**, *18*, 3950. https://doi.org/10.3390/ma18173950  
2. MathWorks. *Partial Differential Equation Toolbox Documentation*. https://www.mathworks.com/help/pde/

---

## Acknowledgments

Capstone research project: *Finite Element Investigation of Heat Dissipation in a 3D Printed Unmanned Aerial Vehicle Frame*.
