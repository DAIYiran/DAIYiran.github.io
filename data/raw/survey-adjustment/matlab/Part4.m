%% ===============================
% PART 4 – CONFIDENCE REGIONS
% ===============================
clear; clc; close all;

%% ===== 1. 输入你的结果 =====

% Adjusted Coordinates（你的结果）
X = [5315.6776; 5706.1588; 5281.0408];
Y = [1434.8314; 1185.8368; 1034.7076];

% Covariance Matrix（你的Cx）
Cx = [ ...
7.4931e-06   3.3734e-06   1.7135e-06  -3.7891e-06   2.6072e-07   1.7377e-06
3.3734e-06   8.8904e-06   2.5062e-06   9.8658e-06   4.5043e-06   6.0143e-06
1.7135e-06   2.5062e-06   1.3147e-05   1.4821e-05   1.0704e-05   5.0866e-06
-3.7891e-06  9.8658e-06   1.4821e-05   8.1423e-05   2.8793e-05   1.6792e-05
2.6072e-07   4.5043e-06   1.0704e-05   2.8793e-05   2.3682e-05   7.8408e-06
1.7377e-06   6.0143e-06   5.0866e-06   1.6792e-05   7.8408e-06   1.4298e-05
];

%% ===== 2. 98%置信区间 =====
chi2_val = 5.991; % χ²(2, 98%)
k = sqrt(chi2_val);

%% ===== 3. 点误差椭圆 =====
n = 3;

a = zeros(n,1);
b = zeros(n,1);
theta = zeros(n,1);

for i = 1:n
    idx = (2*i-1):(2*i);
    Ci = Cx(idx, idx);

    [V,D] = eig(Ci);
    [lambda, order] = sort(diag(D), 'descend');
    V = V(:,order);

    a(i) = k * sqrt(lambda(1));
    b(i) = k * sqrt(lambda(2));
    theta(i) = atan2(V(2,1), V(1,1));
end

%% ===== 4. 相对误差椭圆 =====
pairs = [1 2; 1 3; 2 3];

a_rel = zeros(3,1);
b_rel = zeros(3,1);
theta_rel = zeros(3,1);

for i = 1:3
    p = pairs(i,1);
    q = pairs(i,2);

    Cp = Cx((2*p-1):(2*p),(2*p-1):(2*p));
    Cq = Cx((2*q-1):(2*q),(2*q-1):(2*q));
    Cpq = Cx((2*p-1):(2*p),(2*q-1):(2*q));

    Crel = Cp + Cq - Cpq - Cpq';

    [V,D] = eig(Crel);
    [lambda, order] = sort(diag(D),'descend');
    V = V(:,order);

    a_rel(i) = k * sqrt(lambda(1));
    b_rel(i) = k * sqrt(lambda(2));
    theta_rel(i) = atan2(V(2,1), V(1,1));
end

%% ===== 5. 输出表格（直接写report）=====
fprintf('\n=== POINT ERROR ELLIPSES (98%%) ===\n');
for i=1:n
    fprintf('Station %d: a=%.4f m, b=%.4f m, theta=%.2f deg\n',...
        i+1, a(i), b(i), rad2deg(theta(i)));
end

fprintf('\n=== RELATIVE ERROR ELLIPSES (98%%) ===\n');
for i=1:3
    fprintf('Pair %d-%d: a=%.4f m, b=%.4f m, theta=%.2f deg\n',...
        pairs(i,1)+1, pairs(i,2)+1,...
        a_rel(i), b_rel(i), rad2deg(theta_rel(i)));
end

%% ===== 6. 绘图（完全按老师模板）=====

figure; hold on;

% 控制点
plot(5126.025,1201.875,'ok','markerfacecolor','k')

% 未知点
plot(X,Y,'^k','markerfacecolor','r')

% 连线
plot([5126.025 X(1) X(2)],[1201.875 Y(1) Y(2)],'-g')
plot([X(3) X(3) X(3); X(1) X(2) 5126.025],...
     [Y(3) Y(3) Y(3); Y(1) Y(2) 1201.875],'--k')

% 标号
text([5126.025;X]+5,[1201.875;Y],['1';'2';'3';'4'])

axis equal
grid on
xlabel('X (m)')
ylabel('Y (m)')
title('Network with Error Ellipses')

%% ===== 7. 椭圆 =====
magnif = 1000;

for i=1:n
    ellipse(a(i)*magnif,b(i)*magnif,theta(i),X(i),Y(i),'b');
end

% 相对椭圆（画在中点）
for i=1:3
    xm = (X(pairs(i,1))+X(pairs(i,2)))/2;
    ym = (Y(pairs(i,1))+Y(pairs(i,2)))/2;
    ellipse(a_rel(i)*magnif,b_rel(i)*magnif,theta_rel(i),xm,ym,'r');
end

% 比例尺
errorbar(min(X)-50,min(Y)-50,1,'m')
text(min(X)-45,min(Y)-50,'2 mm')

hold off;