%% 1. INITIALIZE THERMAL PDE MODEL
% Set up a steady-state thermal model
model = createpde("thermal", "steadystate");

%% 2. IMPORT AND PREPARE THE STL GEOMETRY
% Import the clean STEP geometry, preserving the split faces created in
% Fusion for the motor mounts
g = importGeometry(model, "DroneFrame_M.step");

% Plot the geometry to view the face labels to identify where our motor mounts are
figure(1);
pdegplot(model, "FaceLabels", "on", "FaceAlpha", 0.5);
title("Identify Face IDs of Motor Mounts");
%% 3. DEFINE 3D-PRINTED MATERIAL PROPERTIES (ORTHOTROPIC/HOMOGENIZED)
% FDM Material Thermal Conductivity Database (Values in W/mK)
% Sourced directly from Tychanicz-Kwiecien et al. (MDPI)

fdmDatabase = struct();

% PLA Data (at ~50°C from Table 5)
fdmDatabase.PLA.honeycomb. d40  = 0.145;
fdmDatabase.PLA.honeycomb.d60  = 0.164;
fdmDatabase.PLA.honeycomb.d80  = 0.182;
fdmDatabase.PLA.grid.d40       = 0.143;
fdmDatabase.PLA.grid.d60       = 0.151;
fdmDatabase.PLA.grid.d80       = 0.167;
fdmDatabase.PLA.solid.d100     = 0.202;

% PET-G Data (at ~50°C from Table 4)
fdmDatabase.PETG.honeycomb.d40 = 0.145;
fdmDatabase.PETG.honeycomb.d60 = 0.164;
fdmDatabase.PETG.honeycomb.d80 = 0.185;
fdmDatabase.PETG.grid.d40      = 0.138;
fdmDatabase.PETG.grid.d60      = 0.154;
fdmDatabase.PETG.grid.d80      = 0.168;
fdmDatabase.PETG.solid.d100    = 0.211;

% ABS Data (at ~50°C from Table 3)
fdmDatabase.ABS.honeycomb.d40  = 0.134;
fdmDatabase.ABS.honeycomb.d60  = 0.146;
fdmDatabase.ABS.honeycomb.d80  = 0.165;
fdmDatabase.ABS.grid.d40       = 0.127;
fdmDatabase.ABS.grid.d60       = 0.138;
fdmDatabase.ABS.grid.d80       = 0.148;
fdmDatabase.ABS.solid.d100     = 0.184;

% User Input Configuration
selectedMaterial = 'PETG';      
selectedPattern  = 'honeycomb'; 
selectedDensity  = 80;          

% Dynamic Lookup Logic
try
    if selectedDensity == 100
        k_z = fdmDatabase.(selectedMaterial).solid.d100;
    else
        densityField = ['d', num2str(selectedDensity)];
        k_z = fdmDatabase.(selectedMaterial).(selectedPattern).(densityField);
    end
    
    % Orthotropic Scaling
    % FDM prints conduct heat better along the print plane (X-Y) than across layers (Z).
    % In-plane enhancement factor (1.3x) based on FDM thermal shear data.
    inPlaneFactor = 1.3;
    k_x = k_z * inPlaneFactor;
    k_y = k_z * inPlaneFactor;
    
    % Construct the 3-element column vector for orthotropic K
    k_orthotropic = [k_x; k_y; k_z];
    
    % Display for verification
    fprintf('Selected: %s | %s Infill | %d%% Density\n', selectedMaterial, TitleCase(selectedPattern), selectedDensity);
    fprintf('Assigned Orthotropic Thermal Conductivity Tensor:\n');
    fprintf('  kx (In-Plane):  %.3f W/m*K\n', k_x);
    fprintf('  ky (In-Plane):  %.3f W/m*K\n', k_y);
    fprintf('  kz (Out-Plane): %.3f W/m*K\n', k_z);
    
catch
    error('Invalid combination. Please check material, pattern, or density values.');
end

% Pass to model
thermalProperties(model, "ThermalConductivity", k_orthotropic);
%% 4. SET THERMAL BOUNDARY CONDITIONS (BCs)
% Two physical phenomena to model:
%  1. Fixed conduction temperature from the hot motors (operating at 50°C).
%  2. Convective cooling from the propeller wash (acting as a heat sink).

% Group the Face IDs for the 4 Motor Mount Locations
motor_mount_faces = [1, 2, 3, 4]; 

% Apply constant temperature from the motors (Dirichlet boundary conditions)
motor_operating_temp = 50.0; %Temperature in °C
thermalBC(model, "Face", motor_mount_faces, "Temperature", motor_operating_temp);

% Apply Propeller Airflow Convective Cooling
h_propwash   = 50.0;  % Forced convection heat transfer coefficient
ambient_temp = 25.0;  % Ambient air temperature during flight (°C)

% Apply cooling to every face of the 3D model except the hot motor faces.
all_faces = 1:model.Geometry.NumFaces;
cooling_faces = setdiff(all_faces, motor_mount_faces);

% Apply the convective boundary (Robin Boundary Condition) to the remaining faces
thermalBC(model, "Face", cooling_faces, "ConvectionCoefficient", h_propwash, "AmbientTemperature", ambient_temp);
%% 6. GENERATE MESH AND SOLVE PDE
% Make elements no larger than 2mm for fine accuracy.
mesh = generateMesh(model, "Hmax", 0.002);

% Run the FEA solver
results = solve(model);
%% 6. VISUALIZE AND SAVE RESULTS
fig = figure(2);
fig.Color = [0.95, 0.95, 0.95];
fig.Position = [100, 100, 950, 700];

% Plot the 3D temperature data
pdeplot3D(model, "ColorMapData", results.Temperature);
colormap('hot');
c = colorbar;
c.Label.String = 'Temperature (°C)';
c.Label.FontSize = 11;

title("Steady-State Temperature Distribution on Frame", 'FontSize', 14, 'FontWeight', 'bold');
xlabel("X (meters)");
ylabel("Y (meters)");
zlabel("Z (meters)");
%% Helper Function
function out = TitleCase(str)
out = [upper(str(1)), lower(str(2:end))];
end