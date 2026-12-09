%BASE_INIT  base_init — model InitFcn. Runs sim_setup when the parameters are missing
if ~exist('prm', 'var') || ~exist('q0c', 'var')
    sim_setup;
end
