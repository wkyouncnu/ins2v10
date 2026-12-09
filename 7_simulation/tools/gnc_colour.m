function c = gnc_colour(stage)
%GNC_COLOUR  The fixed colour of each stage of the GNC signal chain. The table in CLAUDE.md §11 is the source.
%
%   c = gnc_colour('control')
%
%   Colour carries meaning; it is not decoration. A student who has seen one model knows
%   what a green block is in every other model, so colours are not chosen freely but set only here.
%
%     white: setpoint — what is demanded
%     lavender: is it feasible, how fast
%     blue: guidance — where to go
%     purple: mission logic (Stateflow, mode switching)
%     orange: control — what force is needed for that
%     yellow: thrust allocation — which thruster gives it
%     yellow: thruster
%     green: plant model — how the vehicle responds
%     pink: disturbance (wind · waves · sensor noise)
%     lavender: ROS communication · signal processing
%     grey: logging · scopes · live plots
%
%   Same values as colorFor in tidy_layout.m. If the two disagree, CLAUDE.md wins.

switch lower(strtrim(stage))
    case 'command',                 c = 'white';
    case {'reference','ros'},       c = '[0.87, 0.87, 0.96]';
    case 'guidance',                c = '[0.80, 0.89, 0.98]';
    case 'mission',                 c = '[0.90, 0.83, 0.96]';
    case {'control','controller'},  c = '[1.00, 0.88, 0.72]';
    case {'allocation','thruster'}, c = '[1.00, 0.95, 0.70]';
    case 'plant',                   c = '[0.81, 0.93, 0.81]';
    case 'env',                     c = '[0.98, 0.85, 0.85]';
    case {'measurement','logging'}, c = '[0.93, 0.93, 0.93]';
    otherwise
        error('gnc_colour:stage', 'unknown stage ''%s''.', stage);
end
end
