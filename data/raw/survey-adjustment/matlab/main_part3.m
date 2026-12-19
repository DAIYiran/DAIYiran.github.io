% Surveying Adjustment Part 3 - FINAL VERSION (Submission Ready)
clear; clc; format short g;

%% 1. Load Data
filename = 'Survey_Data.xlsx';
station_table = readtable(filename, 'Sheet', 'Stations');
dist_table    = readtable(filename, 'Sheet', 'Distances');
az_table      = readtable(filename, 'Sheet', 'Azimuths');
ang_table     = readtable(filename, 'Sheet', 'Angles');
prec_table    = readtable(filename, 'Sheet', 'Precision');

is_control = strcmpi(station_table.Type, 'Control');
unk_idx = find(~is_control);
num_unk = length(unk_idx);
num_params = num_unk * 2;

sig_dist_mm = prec_table.Val(1) / 1000;
sig_dist_ppm = prec_table.Val(2) * 1e-6;
sig_az = (prec_table.Val(3) / 3600) * (pi/180);
sig_ang = (prec_table.Val(4) / 3600) * (pi/180);

%% 2. Iteration
max_iter = 10; 
threshold = 1e-6;
iteration = 0;
converged = false;

X_curr = station_table.X;
Y_curr = station_table.Y;

fprintf('--- Starting Iterative Adjustment ---\n');

while ~converged && iteration < max_iter
    iteration = iteration + 1;
    
    num_dist = height(dist_table);
    num_az   = height(az_table);
    num_ang  = height(ang_table);
    num_obs  = num_dist + num_az + num_ang;
    
    A = zeros(num_obs, num_params);
    w = zeros(num_obs, 1);
    V_obs = zeros(num_obs, 1);

    %% Distance
    for i = 1:num_dist
        st1 = dist_table.From(i); st2 = dist_table.To(i);
        L_obs = dist_table.Distance(i);

        xi = X_curr(st1); yi = Y_curr(st1);
        xj = X_curr(st2); yj = Y_curr(st2);

        dx = xj-xi; dy = yj-yi;
        L_calc = sqrt(dx^2+dy^2);

        w(i) = L_calc - L_obs;

        coeffs = [-dx/L_calc -dy/L_calc dx/L_calc dy/L_calc];

        if ~is_control(st1)
            col = (find(unk_idx==st1)-1)*2+1;
            A(i,col:col+1)=coeffs(1:2);
        end
        if ~is_control(st2)
            col = (find(unk_idx==st2)-1)*2+1;
            A(i,col:col+1)=coeffs(3:4);
        end

        V_obs(i)=(sig_dist_mm+sig_dist_ppm*L_obs)^2;
    end

    %% Azimuth
    for i = 1:num_az
        row = num_dist+i;

        st1=az_table.From(i); st2=az_table.To(i);
        Az_obs=(az_table.D(i)+az_table.M(i)/60+az_table.S(i)/3600)*(pi/180);

        xi=X_curr(st1); yi=Y_curr(st1);
        xj=X_curr(st2); yj=Y_curr(st2);

        dx=xj-xi; dy=yj-yi; d2=dx^2+dy^2;

        Az_calc=atan2(dx,dy);
        w(row)=atan2(sin(Az_calc-Az_obs),cos(Az_calc-Az_obs));

        if ~is_control(st1)
            col=(find(unk_idx==st1)-1)*2+1;
            A(row,col:col+1)=[-dy/d2 dx/d2];
        end
        if ~is_control(st2)
            col=(find(unk_idx==st2)-1)*2+1;
            A(row,col:col+1)=[dy/d2 -dx/d2];
        end

        V_obs(row)=sig_az^2;
    end

    %% Angle
    for i = 1:num_ang
        row=num_dist+num_az+i;

        at=ang_table.At(i); fr=ang_table.From(i); to=ang_table.To(i);
        Ang_obs=(ang_table.D(i)+ang_table.M(i)/60+ang_table.S(i)/3600)*(pi/180);

        xi=X_curr(at); yi=Y_curr(at);
        xj=X_curr(fr); yj=Y_curr(fr);
        xk=X_curr(to); yk=Y_curr(to);

        d2_ij=(xj-xi)^2+(yj-yi)^2;
        d2_ik=(xk-xi)^2+(yk-yi)^2;

        Ang_calc=atan2(xk-xi,yk-yi)-atan2(xj-xi,yj-yi);
        w(row)=atan2(sin(Ang_calc-Ang_obs),cos(Ang_calc-Ang_obs));

        ai=(yj-yi)/d2_ij-(yk-yi)/d2_ik;
        bi=-(xj-xi)/d2_ij+(xk-xi)/d2_ik;
        aj=-(yj-yi)/d2_ij; bj=(xj-xi)/d2_ij;
        ak=(yk-yi)/d2_ik; bk=-(xk-xi)/d2_ik;

        sts=[at fr to];
        vals=[ai bi; aj bj; ak bk];

        for s=1:3
            if ~is_control(sts(s))
                col=(find(unk_idx==sts(s))-1)*2+1;
                A(row,col:col+1)=vals(s,:);
            end
        end

        V_obs(row)=sig_ang^2;
    end

    %% Solve
    P=diag(1./V_obs);
    N=A'*P*A;
    U=A'*P*w;

    delta=-(N\U);

    X_curr(unk_idx)=X_curr(unk_idx)+delta(1:2:end);
    Y_curr(unk_idx)=Y_curr(unk_idx)+delta(2:2:end);

    fprintf('Iteration %d: Max correction = %.6f m\n',iteration,max(abs(delta)));

    if max(abs(delta))<threshold
        converged=true;
    end
end

%% 3. Statistics
v=A*delta+w;
dof=num_obs-num_params;
sigma0_sq=(v'*P*v)/dof;

% ===== 数值稳定版本 =====
Cx=sigma0_sq*(N\eye(size(N)));
Cv=sigma0_sq*(inv(P)-A*(N\A'));
Cl_hat=sigma0_sq*(A*(N\A'));

get_corr=@(C) C./sqrt(diag(C)*diag(C)');
Rx=get_corr(Cx);
Rv=get_corr(Cv);
Rl_hat=get_corr(Cl_hat);

%% 4. Tests
alpha=0.01;
chi_low=chi2inv(alpha/2,dof);
chi_high=chi2inv(1-alpha/2,dof);
test_val=dof*sigma0_sq;
pass_fail=(test_val>chi_low && test_val<chi_high);

std_residuals=abs(v)./sqrt(diag(Cv));
tau_crit=norminv(1-alpha/2);
outliers=std_residuals>tau_crit;

%% 5. Final Outputs (COMPLETE VERSION FOR SUBMISSION)

% ===== 修正：避免复数 =====
std_residuals = abs(v) ./ sqrt(abs(diag(Cv)));

% ===== 构造表 =====
T = table((1:num_obs)', v, std_residuals, outliers, ...
    'VariableNames', {'Index', 'Residual', 'Std_Res', 'Is_Outlier'});

fprintf('\n======================================================================\n');
fprintf('                HORIZONTAL NETWORK ADJUSTMENT REPORT (PART 3)         \n');
fprintf('======================================================================\n');

%% [1] Termination Criterion
fprintf('\n[1] TERMINATION CRITERION\n');
fprintf('Criterion: max|delta| < %.8f m\n', threshold);
fprintf('Iterations: %d\n', iteration);

%% [2] Design Matrix A
fprintf('\n[2] DESIGN MATRIX (A)\n');
disp(A);

%% [3] Misclosure Vector w
fprintf('\n[3] MISCLOSURE VECTOR (w)\n');
disp(w);

%% [4] Estimated Parameters (delta)
fprintf('\n[4] ESTIMATED PARAMETERS (delta)\n');
p_names = {};
for i=1:num_unk
    p_names{end+1} = sprintf('Station %d: dX', unk_idx(i));
    p_names{end+1} = sprintf('Station %d: dY', unk_idx(i));
end
disp(table(p_names', delta, 'VariableNames', {'Parameter', 'Correction_m'}));

%% ===== 新增：Adjusted Coordinates（Part4也要用）=====
fprintf('\n[4b] ADJUSTED COORDINATES\n');
for i=1:num_unk
    fprintf('Station %d: X = %.4f m, Y = %.4f m\n', ...
        unk_idx(i), X_curr(unk_idx(i)), Y_curr(unk_idx(i)));
end

%% [5] Residuals & Adjusted Observations
fprintf('\n[5] RESIDUALS & ADJUSTED OBSERVATIONS\n');
fprintf('----------------------------------------------------------------------\n');
fprintf('%-5s | %-10s | %-15s | %-12s | %-15s\n', 'Index', 'Type', 'Obs', 'v', 'Adjusted');
fprintf('----------------------------------------------------------------------\n');

L_obs_vec = [dist_table.Distance; ...
             (az_table.D + az_table.M/60 + az_table.S/3600)*(pi/180); ...
             (ang_table.D + ang_table.M/60 + ang_table.S/3600)*(pi/180)];

L_hat_final = L_obs_vec + v;

obs_types = [repmat({'Distance'}, num_dist, 1); ...
             repmat({'Azimuth'}, num_az, 1); ...
             repmat({'Angle'}, num_ang, 1)];

for i = 1:num_obs
    fprintf('%-5d | %-10s | %15.6f | %12.6f | %15.6f\n', ...
            i, obs_types{i}, L_obs_vec(i), v(i), L_hat_final(i));
end
fprintf('----------------------------------------------------------------------\n');

%% [6] Covariance Matrices
fprintf('\n[6] COVARIANCE MATRIX OF PARAMETERS (Cx)\n');
disp(Cx);

fprintf('\n[7] COVARIANCE MATRIX OF RESIDUALS (Cv)\n');
disp(Cv);

fprintf('\n[8] COVARIANCE MATRIX OF ADJUSTED OBSERVATIONS (Cl_hat)\n');
disp(Cl_hat);

%% [9-11] Correlation Matrices
fprintf('\n[9] CORRELATION MATRIX OF PARAMETERS (Rx)\n');
disp(Rx);

fprintf('\n[10] CORRELATION MATRIX OF RESIDUALS (Rv)\n');
disp(Rv);

fprintf('\n[11] CORRELATION MATRIX OF ADJUSTED OBSERVATIONS (Rl_hat)\n');
disp(Rl_hat);

%% [12] Variance Factor
fprintf('\n[12] ESTIMATED VARIANCE FACTOR\n');
fprintf('sigma0^2 = %.4f\n', sigma0_sq);

%% [13] Chi-square Test
fprintf('\n[13] VARIANCE FACTOR TEST (99%%)\n');
fprintf('dof = %d\n', dof);
fprintf('Test value = %.4f\n', test_val);
fprintf('Critical range = [%.4f , %.4f]\n', chi_low, chi_high);

if pass_fail
    fprintf('Result: PASS\n');
else
    fprintf('Result: FAIL\n');
end

%% [14-15] Standardised Residuals & Outliers
fprintf('\n[14-15] STANDARDISED RESIDUALS & OUTLIERS\n');
fprintf('Critical value = %.4f\n', tau_crit);
disp(T);

num_outliers = sum(outliers);
if num_outliers > 0
    fprintf('[16] %d OUTLIER(S): %s\n', num_outliers, num2str(find(outliers)'));
else
    fprintf('[16] NO OUTLIERS DETECTED\n');
end

fprintf('\n======================== END OF REPORT ===============================\n');