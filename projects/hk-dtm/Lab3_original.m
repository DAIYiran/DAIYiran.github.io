clc
clear

%% Generate random sampling points (100 points, range 0-100)
% Randomly generate 100 sampling points whose x, y, and z are evenly sampled from 0 to 100
data = 100 * rand(100,3);

% Categorize the data and store it in matrix
x = data(:,1);
y = data(:,2);
z = data(:,3);

%% Plot original data
figure('Position', [100, 100, 1400, 800]);
subplot(2,2,1)
scatter3(x, y, z, 40, z, 'filled');
% Label x y z axis
xlabel('X', 'FontSize', 16);
ylabel('Y', 'FontSize', 16);
zlabel('Z', 'FontSize', 16);
% Give a title
title('Original data', 'FontSize', 18);
% Show the range of elevation value
colorbar
grid on

%% 2nd Order Polynomial Interpolation with Best Fitting

% Create grid network (from (0,0) to (100,100) with 2 meter interval)
grid_x = [0: 2: 100]';
grid_y = grid_x;
% Initialize grid_z for polynomial interpolation
grid_z_poly = zeros(length(grid_x), length(grid_y));

% Find polynomial coefficients
% Construct design matrix A
A = [ones(size(data,1),1) x y x.*y x.^2 y.^2];
% Solve for coefficients using least squares
a = A\z;

% Calculate Z values for grid points using polynomial interpolation
for i = 1:length(grid_x)
    for j = 1:length(grid_y)
        grid_z_poly(i,j) = a(1) + a(2)*grid_x(i) + a(3)*grid_y(j) + ...
                           a(4)*grid_x(i)*grid_y(j) + a(5)*grid_x(i)^2 + a(6)*grid_y(j)^2;
    end
end

% Plot 2nd order polynomial interpolation surface
subplot(2,2,2)
s = mesh(grid_x, grid_y, grid_z_poly);
s.FaceColor = 'flat';
% Label x y z axis
xlabel('X', 'FontSize', 16);
ylabel('Y', 'FontSize', 16);
zlabel('Z', 'FontSize', 16);
% Give a title
title('2nd Order Polynomial Interpolation', 'FontSize', 18);
% Show the range of elevation value
colorbar
grid on

%% Weighted Averaging Interpolation

% Initialize grid_z for weighted averaging
grid_z_wa = zeros(length(grid_x), length(grid_y));

% Find the nearest n points for weighted averaging
n = 5;

% Calculate Z values for grid points using weighted averaging
for i = 1:length(grid_x)
    for j = 1:length(grid_y)
        % Calculate distance squared from current grid point to all sampling points
        d2 = (grid_x(i) - x).^2 + (grid_y(j) - y).^2;
        
        % Sort distances and get indices
        [sorted_d2, index] = sort(d2);
        
        % Calculate weights (inverse of distance squared)
        w = (sorted_d2(1:n)).^(-1);
        
        % Calculate weighted z values
        wz = w .* z(index(1:n));
        
        % Calculate weighted average
        grid_z_wa(i,j) = sum(wz) / sum(w);
    end
    
end

% Plot weighted averaging surface
subplot(2,2,3)
s = mesh(grid_x, grid_y, grid_z_wa);
s.FaceColor = 'flat';
% Label x y z axis
xlabel('X', 'FontSize', 16);
ylabel('Y', 'FontSize', 16);
zlabel('Z', 'FontSize', 16);
% Give a title
title('Weighted Averaging', 'FontSize', 18);
% Show the range of elevation value
colorbar
grid on

%% Comparison of Two Surfaces (Deviation)

% Calculate deviation between polynomial interpolation and weighted averaging
grid_z_deviation = grid_z_poly - grid_z_wa;

% Plot deviation surface
subplot(2,2,4)
s = mesh(grid_x, grid_y, grid_z_deviation);
s.FaceColor = 'flat';
% Label x y z axis
xlabel('X', 'FontSize', 16);
ylabel('Y', 'FontSize', 16);
zlabel('Deviation', 'FontSize', 16);
% Give a title
title('Comparison of Two Surfaces', 'FontSize', 18);
% Show the range of elevation value
colorbar
grid on

%% Add overall title with your name and student ID
% Please replace 'YourName_YourStudentID' with your actual name and student ID
sgtitle('DAIYiran24113087d', 'FontSize', 24, 'FontWeight', 'bold');

%% Save the figure as TIF file
% Please replace 'YourName_YourStudentID' with your actual name and student ID
% saveas(gcf, 'Lab3.tif');



