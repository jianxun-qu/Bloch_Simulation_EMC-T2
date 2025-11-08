function BOXPARA = auxil_BoxParaEnum_Init()

BOXPARA.PosXNum = 1;
BOXPARA.PosYNum = 1;
BOXPARA.PosZNum = 1;
BOXPARA.PosXLim = [0 0]; % [ mm ]
BOXPARA.PosYLim = [0 0]; % [ mm ]
BOXPARA.PosZLim = [0 0]; % [ mm ]
BOXPARA.B0Num = 1; % [ Hz ]
BOXPARA.B1Num = 1; % [ Scale ]
BOXPARA.T1Num = 1; % [ ms ]
BOXPARA.T2Num = 1; % [ ms ]

BOXPARA.SpinNum = 1;

BOXPARA.PosXArr = 0;
BOXPARA.PosYArr = 0;
BOXPARA.PosZArr = 0;
BOXPARA.B0Arr = 0;
BOXPARA.B1Arr = 1;
BOXPARA.T1Arr = -1; % -1 ignores relaxation
BOXPARA.T2Arr = -1; % -1 ignores relaxation

end