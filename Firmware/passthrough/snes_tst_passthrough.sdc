create_clock -name MCLKOSC -period 69.841 [get_ports MCLKOSC]
derive_pll_clocks
derive_clock_uncertainty

set_false_path -from [get_ports {VBLANK HBLANK}]

set_max_delay -from [get_ports CSYNCI] -to [get_ports CSYNCO]  20.0
set_max_delay -from [get_ports RESETI] -to [get_ports RESETO]  20.0
set_max_delay -from [get_ports OVER1]  -to [get_ports OVERPAT] 20.0
set_min_delay -from [get_ports {CSYNCI RESETI OVER1}] -to [get_ports {CSYNCO RESETO OVERPAT}] 0.0
