function RFSBB = auxil_PSD_RF_Freq_Phase(RFSBB, Freq_Hz, Phs_ini)

phs = RFSBB.phs_arr;
tp = RFSBB.tp_arr;

phs = phs + Freq_Hz * (tp - tp(1)) * (2*pi) * (1/1E6) + Phs_ini;

RFSBB.phs_arr = phs;

end