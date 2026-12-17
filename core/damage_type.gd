class_name DamageType
## SHARED CONTRACT #1 - damage types.
## Every attack carries exactly one of these. A unit lists the types it ignores in
## UnitStats.immunities (e.g. every virus ignores ANTIBIOTIC: antibiotics only work on bacteria).
## Add new types freely; rename or remove only with both owners' agreement.

const PHYSICAL := &"physical"         ## Plain hits (commander spear, unit attacks)
const PHAGOCYTOSIS := &"phagocytosis" ## Macrophage / neutrophil swallowing
const ANTIBODY := &"antibody"         ## Specific: set DamageInfo.target_form (see damage_info.gd)
const KILLER_T := &"killer_t"         ## Cytotoxic T cells destroying infected cells
const ANTIBIOTIC := &"antibiotic"     ## Bacteria only
const ACID := &"acid"                 ## Stomach acid
const FEVER := &"fever"
const TOXIN := &"toxin"               ## Bacterial toxins
const WASH := &"wash"                 ## Soap and water washing microbes off the hands
