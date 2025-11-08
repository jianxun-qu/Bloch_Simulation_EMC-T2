clear all
close all
clc

addpath ./auxil_fun
addpath ./compiled
addpath ./RF

% Protocol Para
Prot_Thickness_mm = 2; % [ mm ]
Prot_EchoSpacing_us = 10000; % [ us ]
Prot_ETL = 16;

% Simulation Box Parameter

BOXPARA = auxil_BoxParaEnum_Init();

BOXPARA.PosXNum = 1;
BOXPARA.PosYNum = Prot_ETL * 2 + 1; % for Fast Spin Echo sequnce, pleae use 2 x number of refocus pulses + 1
BOXPARA.PosZNum = 200;
BOXPARA.PosXLim = [-1, 1] * 0;
BOXPARA.PosYLim = [-1, 1] * 1;
BOXPARA.PosZLim = [-1, 1] * 2;
BOXPARA.B0Arr = 1;
BOXPARA.B1Arr = 1; 
BOXPARA.T1Arr = [ 1000 ];
BOXPARA.T2Arr = [ 100 ];

BOXPARA = auxil_BoxParaEnum_Process(BOXPARA);

% Pulse Para

% Normal, FatSat
% SE2560A90_opt_th1: 2048
% GAUSS5120_B375: 5120

% Normal, SPAIR
% SE2560A90_opt_th1: 2560
% GAUSS5120_B375: 3840

% LowSAR
% GAUSS5120_B375: 1792
% GAUSS5120_B375: 3072

PSD_RF_Excit_Duration_us = 2560; % us
PSD_RF_Refoc_Duration_us = 3840; % us
PSD_Refoc_Thickness_Factor = 1.0; % in pulse sequence

PSD_Grad_Excit_Rwd_Duration_us = 500; % [ us ]
PSD_Grad_Crusher_Duration_us_us = 500; % [ us ]

% Prep Excite RF
RF_REF = [];
load('SE2560A90_opt_th1.mat');
RF_REF = rf;

SBB_Excit_RF = auxil_PSD_RF_Load_Siemens(RF_REF, PSD_RF_Excit_Duration_us, 90/180*pi, Prot_Thickness_mm);
SBB_Excit_RF.phs_arr = SBB_Excit_RF.phs_arr + pi; % add PI to make sure SpinY is positive

auxil_PSD_Plot(SBB_Excit_RF);

Excit_M0 = auxil_PSD_Grad_Calc_M0(SBB_Excit_RF);

SBB_Excit_RWD = auxil_PSD_Grad_Rect([0, 0, -Excit_M0(3)/2 * 1.0], PSD_Grad_Excit_Rwd_Duration_us);

SBB_Excit_FillTime = auxil_PSD_Wait(Prot_EchoSpacing_us/2 - PSD_RF_Excit_Duration_us/2 - PSD_Grad_Excit_Rwd_Duration_us - PSD_RF_Refoc_Duration_us/2 - PSD_Grad_Crusher_Duration_us_us);

% Prep Refoc RF
RF_REF = [];
load('GAUSS5120_B375.mat');
RF_REF = rf;

SBB_Refoc_RF = auxil_PSD_RF_Load_Siemens(RF_REF, PSD_RF_Refoc_Duration_us, 180/180*pi, Prot_Thickness_mm * PSD_Refoc_Thickness_Factor);
SBB_Refoc_RF.phs_arr = SBB_Refoc_RF.phs_arr + pi/2;


auxil_PSD_Plot(SBB_Refoc_RF);

CrusherM0 = auxil_PSD_Calc_Crusher_M0(2, pi*4);

SBB_Refoc_Crusher = auxil_PSD_Grad_Rect([CrusherM0, CrusherM0, 0], PSD_Grad_Crusher_Duration_us_us);

SBB_Refoc_FillTime = auxil_PSD_Wait(Prot_EchoSpacing_us/2 - PSD_RF_Refoc_Duration_us/2 - PSD_Grad_Crusher_Duration_us_us);

% Logging

SpinY4Log = [];
SpinX4Log = [];
SpinXY4Log = [];

tic
    
% SpinState

SPINSTATE = auxil_SpinState_Init_BoxParaEnum(BOXPARA);

% Run Excit

SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Excit_RF);
SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Excit_RWD);
SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Excit_FillTime);

toc

% Run Refoc

for idx = 1:Prot_ETL
    
    if idx > 1
        SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Refoc_FillTime);
    end
    
    SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Refoc_Crusher);
    SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Refoc_RF);
    SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Refoc_Crusher);
    
    SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Refoc_FillTime);

    [SpinX, SpinY, ~] = auxil_SpinState_ProfileZ(SPINSTATE, BOXPARA);
    
    SpinXY = (SpinX.^2 + SpinY.^2).^0.5;
    
    SpinY4Log = cat(4, SpinY4Log, SpinY);
    SpinX4Log = cat(4, SpinX4Log, SpinX);
    SpinXY4Log = cat(4, SpinXY4Log, SpinXY);
    
    toc

end

toc

figure('Color', [1,1,1]);
plot(BOXPARA.PosZArr, squeeze(SpinY4Log(:,:,:,1:6)), 'LineWidth', 4); grid on; hold on
set(gca, 'FontSize', 15, 'FontWeight', 'bold');
ylim([0.0 1.0])
xlabel('Position (mm)', 'FontSize', 15, 'FontWeight', 'bold');
ylabel('Signal (a.u.)', 'FontSize', 15, 'FontWeight', 'bold');

legend(...
    'Echo 1',...
    'Echo 2',...
    'Echo 3',...
    'Echo 4',...
    'Echo 5',...
    'Echo 6');


Sig_along_ETL = squeeze(SpinY4Log);
figure('Color', [1,1,1]);

plot(1:Prot_ETL, Sig_along_ETL(101:10:151, :), 'LineWidth', 4); grid on; hold on
plot(1:Prot_ETL, mean(Sig_along_ETL, 1), '*-k', 'LineWidth', 4); hold on
set(gca, 'FontSize', 15, 'FontWeight', 'bold');

ylim([0 1.0])
xlabel('Echo Index', 'FontSize', 15);
ylabel('Signal (a.u.)', 'FontSize', 15);

t2model = inline('beta(1)*exp(-X/beta(2))+beta(3)', 'beta', 'X');
te_arr = (1:16)*10;
sig_arr = mean(Sig_along_ETL, 1);
beta0 = [1.0, 100.0, 0.0];
beta = nlinfit(te_arr(3:end), sig_arr(3:end), t2model, beta0);
sig_arr_fit = beta(1)*exp(-te_arr./beta(2))+beta(3);
plot(1:Prot_ETL, sig_arr_fit, 'r--','LineWidth', 4); hold on
beta(2)

legend(...
    '0.0 mm iso-center',...
    '0.2 mm off-center',...
    '0.4 mm off-center',...
    '0.6 mm off-center',...
    '0.8 mm off-center',...
    '1.0 mm off-center',...
    'Mean Signal',...
    'Fitted Curve');

[PosZ4Mesh, Echo4Mesh] = ndgrid(BOXPARA.PosZArr, 1:Prot_ETL);
f = figure('Color', [1,1,1]);
m = mesh(PosZ4Mesh, Echo4Mesh, squeeze(SpinY4Log));
view([135 45])
xlabel('Position (mm)','FontSize',12);
ylabel('Echo Index', 'FontSize',12);
zlabel('Signal (a.u.)', 'FontSize',12);
zlim([0 1])


