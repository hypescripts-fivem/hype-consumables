// Ready-made effect names for the hunger / thirst effects (same set as hype-addictions' effect presets).
// Admins can always pick "Custom" and type any other GTA name.
export type EffectKind = 'screen' | 'timecycle' | 'walk' | 'shake';

export const EFFECT_PATTERN = /^[\w\-@.]{1,64}$/;

export const effectPresets: Record<EffectKind, { label: string; value: string }[]> = {
    screen: [
        { label: 'Drugs driving', value: 'DrugsDrivingIn' },
        { label: 'Aliens fight (colour pulse)', value: 'DrugsMichaelAliensFight' },
        { label: 'Clowns fight (colour pulse)', value: 'DrugsTrevorClownsFight' },
        { label: 'DMT flight', value: 'DMT_flight' },
        { label: 'Tazed', value: 'Dont_tazeme_bro' },
        { label: 'Dog vision', value: 'ChopVision' },
        { label: 'Rampage (red)', value: 'Rampage' },
    ],
    timecycle: [
        { label: 'Grey, washed', value: 'spectator5' },
        { label: 'Wobbly', value: 'drug_wobbly' },
        { label: 'Drunk', value: 'Drunk' },
        { label: 'Drug haze', value: 'drug_flying_base' },
        { label: 'Blur', value: 'hud_def_blur' },
    ],
    walk: [
        { label: 'Slightly drunk', value: 'move_m@drunk@slightlydrunk' },
        { label: 'Drunk', value: 'move_m@drunk@moderatedrunk' },
        { label: 'Very drunk', value: 'move_m@drunk@verydrunk' },
        { label: 'Injured', value: 'move_m@injured' },
        { label: 'Sad', value: 'move_m@sad@a' },
    ],
    shake: [
        { label: 'Drunk', value: 'DRUNK_SHAKE' },
        { label: 'Shaking hands', value: 'HAND_SHAKE' },
        { label: 'Vibration', value: 'VIBRATE_SHAKE' },
        { label: 'Road vibration', value: 'ROAD_VIBRATION_SHAKE' },
    ],
};
