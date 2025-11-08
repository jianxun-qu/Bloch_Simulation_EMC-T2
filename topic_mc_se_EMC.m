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
Prot_FlipAngle = 180;

% Simulation Box Parameter

BOXPARA = auxil_BoxParaEnum_Init();

BOXPARA.PosXNum = 1;
BOXPARA.PosYNum = Prot_ETL * 2 + 1;
BOXPARA.PosZNum = 100;
BOXPARA.PosXLim = [-1, 1] * 0;
BOXPARA.PosYLim = [-1, 1] * 1;
BOXPARA.PosZLim = [-1, 1] * 2;
BOXPARA.B0Arr = 0;
BOXPARA.B1Arr = [ 40: 2: 140 ]/100; 
BOXPARA.T1Arr = [ 1350 ]; 
BOXPARA.T2Arr = [ 10: 1: 99, 100: 2: 198, 200: 20: 1000 ];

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

SpinX4Log = [];
SpinY4Log = [];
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
    
    if idx == 1
        SBB_Refoc_RF = auxil_PSD_RF_Load_Siemens(RF_REF, PSD_RF_Refoc_Duration_us, (Prot_FlipAngle + 180)/2/180*pi, Prot_Thickness_mm * PSD_Refoc_Thickness_Factor);
        SBB_Refoc_RF.phs_arr = SBB_Refoc_RF.phs_arr + pi/2;
    elseif idx > 1
        SBB_Refoc_RF = auxil_PSD_RF_Load_Siemens(RF_REF, PSD_RF_Refoc_Duration_us, Prot_FlipAngle/180*pi, Prot_Thickness_mm * PSD_Refoc_Thickness_Factor);
        SBB_Refoc_RF.phs_arr = SBB_Refoc_RF.phs_arr + pi/2;
    end
    
    SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Refoc_RF);
    SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Refoc_Crusher);
    
    SPINSTATE = auxil_Simu_Static_B0_B1_Relax_3D(SPINSTATE, SBB_Refoc_FillTime);

    [SpinX, SpinY, ~] = auxil_SpinState_PixelMean(SPINSTATE, BOXPARA);
    
    SpinY4Log = cat(8, SpinY4Log, SpinY);
    SpinX4Log = cat(8, SpinX4Log, SpinX);
    
    toc

end

toc

[Dict_B0, Dict_B1, Dict_T1, Dict_T2] = ndgrid(BOXPARA.B0Arr, BOXPARA.B1Arr, BOXPARA.T1Arr, BOXPARA.T2Arr);

DICT = squeeze(cat(5, Dict_B0, Dict_B1, Dict_T1, Dict_T2));
SIG = squeeze(SpinY4Log);

save SIG_Normal_T11350_FA180_TE10000x16.mat SIG DICT

