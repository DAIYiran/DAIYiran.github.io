%% ========================================================================
% main_part2_final.m
% ------------------------------------------------------------------------
% Horizontal network adjustment  (Part 2 – non‑iterative parametric model)
% Reads converted text files (decimal degrees), builds observation equations,
% computes single linearised least‑squares adjustment and outputs results.
%
% Required files in current folder:
%   distances.txt   azimuth.txt   angles.txt   coordinates.txt
% ------------------------------------------------------------------------
clear; clc; format short;

%% =========================
% 1. READ DATA
% =========================
dist = readmatrix('distances.txt');   % From To Distance (m)
az   = readmatrix('azimuth.txt');     % From To Azimuth (decimal degrees)
ang  = readmatrix('angles.txt');      % At  From  To  Angle (decimal degrees)
coord = readmatrix('coordinates.txt');% ID  Type(0=Unknown 1=Control)  X  Y

ids = coord(:,1);
types = coord(:,2);         % 0 = Unknown, 1 = Control
X = coord(:,3);
Y = coord(:,4);

unkIdx = find(types==0);    % unknown point IDs
nU = numel(unkIdx)*2;       % number of unknown parameters (X,Y pairs)

%% =========================
% 2. FORM DESIGN MATRIX A AND MIS‑CLOSURE w
% =========================
nObs = size(dist,1) + size(az,1) + size(ang,1);
A = zeros(nObs,nU);
w = zeros(nObs,1);
row = 1;

%% -------- DISTANCE --------
for k=1:size(dist,1)
    i=dist(k,1); j=dist(k,2);
    dx = X(j)-X(i); dy = Y(j)-Y(i);
    d  = sqrt(dx^2+dy^2);
    w(row) = dist(k,3) - d;

    for u=1:numel(unkIdx)
        p = unkIdx(u);
        if p==i
            A(row,2*u-1) = -dx/d;
            A(row,2*u)   = -dy/d;
        elseif p==j
            A(row,2*u-1) =  dx/d;
            A(row,2*u)   =  dy/d;
        end
    end
    row=row+1;
end

%% -------- AZIMUTH (decimal degrees → radians) --------
for k=1:size(az,1)
    i=az(k,1); j=az(k,2);
    az_obs = deg2rad(az(k,3));     % already decimal degrees in file

    dx = X(j)-X(i); dy = Y(j)-Y(i);
    az_comp = atan2(dy,dx);

    dAz = wrapToPi(az_obs - az_comp);
    w(row)=dAz;

    r2 = dx^2 + dy^2;              % squared distance
    for u=1:numel(unkIdx)
        p = unkIdx(u);
        if p==i
            A(row,2*u-1) =  dy/r2;
            A(row,2*u)   = -dx/r2;
        elseif p==j
            A(row,2*u-1) = -dy/r2;
            A(row,2*u)   =  dx/r2;
        end
    end
    row=row+1;
end

%% -------- ANGLE (decimal degrees → radians) --------
for k=1:size(ang,1)
    at = ang(k,1); f = ang(k,2); t = ang(k,3);
    ang_obs = deg2rad(ang(k,4));   % already decimal degrees

    % compute computed angle
    az1 = atan2(Y(f)-Y(at), X(f)-X(at));
    az2 = atan2(Y(t)-Y(at), X(t)-X(at));

    % ✅ Correct direction of angle
    ang_comp = wrapToPi(az1 - az2);

    dAng = wrapToPi(ang_obs - ang_comp);
    w(row)=dAng;

    % partial derivatives (analytical model)
    r1 = (X(f)-X(at))^2 + (Y(f)-Y(at))^2;
    r2 = (X(t)-X(at))^2 + (Y(t)-Y(at))^2;

    for u=1:numel(unkIdx)
        p = unkIdx(u);
        if p==f
            A(row,2*u-1)=-(Y(f)-Y(at))/r1;
            A(row,2*u)  =(X(f)-X(at))/r1;
        elseif p==t
            A(row,2*u-1)=(Y(t)-Y(at))/r2;
            A(row,2*u)  =-(X(t)-X(at))/r2;
        elseif p==at
            A(row,2*u-1)= -(-(Y(f)-Y(at))/r1 + (Y(t)-Y(at))/r2);
            A(row,2*u)  = -((X(f)-X(at))/r1 - (X(t)-X(at))/r2);
        end
    end
    row=row+1;
end

%% =========================
% 3. WEIGHT MATRIX
% =========================
sig = [];
for k=1:size(dist,1)
    sig = [sig; 0.002 + 2e-6*dist(k,3)];
end
sig = [sig; repmat(1/206265,size(az,1),1)];
sig = [sig; repmat(4/206265,size(ang,1),1)];
P = diag(1./(sig.^2));

%% =========================
% 4. SOLVE NORMAL EQUATIONS
% =========================
N = A'*P*A;
n = A'*P*w;
delta = -N\n;          % negative sign for least‑squares correction
Cx = inv(N);            % covariance matrix (σ₀² = 1)

%% =========================
% 5. UPDATE COORDINATES
% =========================
Xadj = X; Yadj = Y;
for u=1:numel(unkIdx)
    Xadj(unkIdx(u)) = X(unkIdx(u)) + delta(2*u-1);
    Yadj(unkIdx(u)) = Y(unkIdx(u)) + delta(2*u);
end

%% =========================
% 6. DISPLAY RESULTS
% =========================
disp('------------------------------------------------------')
disp('Design matrix  A =');  disp(A)
disp('Mis‑closure vector  w =');  disp(w)
disp('Diagonal of weight matrix P =');  disp(diag(P))
disp('Parameter corrections  δ =');  disp(delta)
disp('Adjusted coordinates (m):')
for u=1:numel(unkIdx)
    fprintf('Point %d :  X = %.4f ,  Y = %.4f\n', ...
        unkIdx(u), Xadj(unkIdx(u)), Yadj(unkIdx(u)));
end
disp('Covariance matrix of adjusted parameters  (Cx) =')
disp(Cx)
disp('Part 2 processing complete – no iteration performed.')
disp('------------------------------------------------------')

%% =========================
%  Helper function
% =========================
function ang = wrapToPi(a)
% Wrap angles to (‑pi, pi]
ang = mod(a+pi,2*pi)-pi;

end
