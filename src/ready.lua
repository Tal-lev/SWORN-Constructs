---@meta _
-- globals we define are private to our plugin!
---@diagnostic disable: lowercase-global

local MONK_ANIM_TARGETS = {
	["MelinoeIdle"] = "_Idle",
	["MelinoeActionIdle"] = "_Idle",
	["Melinoe_Staff_Idle"] = "_Idle",
	["MelinoeStart"] = "_Run",
	["Melinoe_Staff_Run_Start"] = "_Run",
	["MelinoeRun"] = "_Run",
	["Melinoe_Staff_Run_FireLoop"] = "_Run",
	["MelinoeSprint"] = "_Run",
	["Melinoe_Staff_Sprint_FireLoop"] = "_Run",
	["MelinoeStop"] = "_Idle",
	["Melinoe_Staff_Run_End"] = "_Idle",
	["MelinoeDashStart"] = "_Run",
	["Melinoe_Staff_Dash_Start"] = "_Run",
	["MelinoeDash"] = "_Run",
	["Melinoe_Staff_Dash_Fire"] = "_Run",
	["MelinoeGetHit"] = "_Idle",
	["Melinoe_GetHit_LastStand"] = "_Idle",
	["Melinoe_Staff_GetHit"] = "_Idle",
	["Melinoe_Staff_GetHit_LastStand"] = "_Idle",
	["Melinoe_Staff_Attack1_Start"] = "_Idle",
	["Melinoe_Staff_Attack1_Fire"] = "_Attack1",
	["Melinoe_Staff_Attack1_End"] = "_Idle",
	["Melinoe_Staff_Attack2_Start"] = "_Idle",
	["Melinoe_Staff_Attack2_Fire"] = "_Attack2",
	["Melinoe_Staff_Attack2_End"] = "_Idle",
	["Melinoe_Staff_Attack3_Start"] = "_Idle",
	["Melinoe_Staff_Attack3_Fire"] = "_Attack3",
	["Melinoe_Staff_Attack3_End"] = "_Idle",
	["Melinoe_Staff_AttackDash1_Start"] = "_Idle",
	["Melinoe_Staff_AttackDash1_Fire"] = "_Attack1",
	["Melinoe_Staff_AttackDash1_End"] = "_Idle",
	["Melinoe_Staff_AttackEx1_Start"] = "_SpecialCharge",
	["Melinoe_Staff_AttackEx1_Start_Fast"] = "_SpecialCharge",
	["Melinoe_Staff_AttackEx1_StartLoop"] = "_SpecialCharge",
	["Melinoe_Staff_AttackEx1_Fire"] = "_SpecialSlam",
	["Melinoe_Staff_AttackEx1_End"] = "_Idle",
	["Melinoe_Staff_Special1_Start"] = "_SpecialCharge",
	["Melinoe_Staff_Special1_StartLoop"] = "_SpecialCharge",
	["Melinoe_Staff_Special1_Fire"] = "_SpecialSlam",
	["Melinoe_Staff_SpecialEx1_Fire"] = "_SpecialSlam",
	["Melinoe_Staff_Special1_End"] = "_Idle",
	["Melinoe_Staff_SpecialEx1_End"] = "_Idle",
	["Melinoe_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Staff_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Staff_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Cast_Fire"] = "_SpecialSlam",
	["Melinoe_Staff_Cast_Fire"] = "_SpecialSlam",
	["Melinoe_Cast_Fire_Quick"] = "_SpecialSlam",
	["Melinoe_Staff_Cast_Fire_Quick"] = "_SpecialSlam",
	["Melinoe_Cast_End"] = "_Idle",
	["Melinoe_Staff_Cast_End"] = "_Idle",
	["Melinoe_CrossCast_Start"] = "_SpecialSlam",
	["Melinoe_Staff_CrossCast_Start"] = "_SpecialSlam",
	["Melinoe_ForwardCast_Unequip"] = "_Idle",
	["Melinoe_Staff_ForwardCast_Unequip"] = "_Idle",
	["MelinoeInteract"] = "_Interact",
	["MelinoeInteractWeaponless"] = "_Interact",
	["Melinoe_Staff_Interact"] = "_Interact",
	["Melinoe_Staff_InteractUnequip"] = "_Interact",
	["Melinoe_Staff_Equip"] = "_Interact",
	["Melinoe_Staff_Unequip"] = "_Idle",
	["Melinoe_InteractToEquip"] = "_Interact",
	["MelinoeBoonPreInteract"] = "_Interact",
	["MelinoeBoonInteract"] = "_Interact",
	["MelinoeBoonInteractLoop"] = "_Idle",
	["MelinoeBoonInteractPowerUp"] = "_Interact",
	["MelinoeBoonInteractPowerUpCancellable"] = "_Interact",
	["MelinoeIdlePostInteract"] = "_Idle",
	["MelinoeDeathReEnter"] = "_Idle",
	["MelinoeDeathReEnterHeadUp"] = "_Idle",
	["MelinoeDeathReEnterToIdle"] = "_Idle",
	["MelinoeDeathReEnterToIdleCancelable"] = "_Idle",
	["Melinoe_DeathHover_Start"] = "_Idle",
	["MelinoeCrossCastAnticReverse"] = "_Idle",
	["MelinoeEquip"] = "_Interact",
	["Melinoe_Drop_Exit_Start"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_FireLoop"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_End"] = "_Idle",
	["Melinoe_Drop_Entrance_Fire"] = "_SpecialSlam",
	["Melinoe_Drop_Entrance_Fire_NoEquip"] = "_SpecialSlam",
	["Melinoe_HeroLanding"] = "_Idle",
	["Melinoe_Combat_Return_ReEnter"] = "_Idle",
	["Melinoe_Witchcraft_Start"] = "_SpecialCharge",
	["Melinoe_Witchcraft_End"] = "_Idle",
	["MelinoeSpellCharge"] = "_SpecialCharge",
	["MelinoeSpellMovingCharge"] = "_SpecialCharge",
	["MelinoeSpellFire"] = "_SpecialSlam",
	["MelinoeSpellFireHold"] = "_SpecialCharge",
	["MelinoeSpellFireHoldFrame"] = "_SpecialCharge",
	["MelinoeSpellFireCancellable"] = "_SpecialSlam",
	["MelinoeSpellMovingFire"] = "_SpecialSlam",
	["MelinoeSpellFireReturn"] = "_Idle",
	["MelinoeSpellMovingReturnToIdle"] = "_Idle",
	["MelinoeSpellStanding"] = "_Idle",
}

local VIGILANTE_ANIM_TARGETS = {
	["MelinoeIdle"] = "_Idle",
	["MelinoeActionIdle"] = "_Idle",
	["Melinoe_Dagger_Idle"] = "_Idle",
	["MelinoeStart"] = "_Run",
	["Melinoe_Dagger_Run_Start"] = "_Run",
	["MelinoeRun"] = "_Run",
	["Melinoe_Dagger_Run_FireLoop"] = "_Run",
	["MelinoeSprint"] = "_Run",
	["Melinoe_Dagger_Sprint_FireLoop"] = "_Run",
	["MelinoeStop"] = "_Idle",
	["Melinoe_Dagger_Run_End"] = "_Idle",
	["MelinoeDashStart"] = "_Dash",
	["Melinoe_Dagger_Dash_Start"] = "_Dash",
	["MelinoeDash"] = "_Dash",
	["Melinoe_Dagger_Dash_Fire"] = "_Dash",
	["MelinoeGetHit"] = "_Idle",
	["Melinoe_GetHit_LastStand"] = "_Idle",
	["Melinoe_Dagger_GetHit"] = "_Idle",
	["Melinoe_Dagger_GetHit_LastStand"] = "_Idle",
	["Melinoe_Dagger_AttackLeft_Start"] = "_Idle",
	["Melinoe_Dagger_AttackLeft_Fire"] = "_Attack1",
	["Melinoe_Dagger_AttackLeft_End"] = "_Idle",
	["Melinoe_Dagger_AttackRight_Start"] = "_Idle",
	["Melinoe_Dagger_AttackRight_Fire"] = "_Attack2",
	["Melinoe_Dagger_AttackRight_End"] = "_Idle",
	["Melinoe_Dagger_AttackSpin_Start"] = "_Idle",
	["Melinoe_Dagger_AttackSpin_Fire"] = "_Attack3",
	["Melinoe_Dagger_AttackStabs_Start"] = "_Idle",
	["Melinoe_Dagger_AttackStabs_Fire"] = "_Attack3",
	["Melinoe_Dagger_AttackStabs_FireLoop"] = "_Attack3",
	["Melinoe_Dagger_AttackStabs_End"] = "_Idle",
	["Melinoe_Dagger_AttackDouble_Start"] = "_Idle",
	["Melinoe_Dagger_AttackDouble_StartLoop"] = "_SpecialCharge",
	["Melinoe_Dagger_AttackDouble_Fire"] = "_Attack4",
	["Melinoe_Dagger_AttackDouble_End"] = "_Idle",
	["Melinoe_Dagger_AttackEx1_Start"] = "_SpecialCharge",
	["Melinoe_Dagger_AttackEx1_Fire"] = "_Special",
	["Melinoe_Dagger_AttackEx1_End"] = "_Idle",
	["Melinoe_Dagger_Special_Start"] = "_SpecialCharge",
	["Melinoe_Dagger_Special_StartLoop"] = "_SpecialCharge",
	["Melinoe_Dagger_Special_Fire"] = "_Special",
	["Melinoe_Dagger_Special_End"] = "_Idle",
	["Melinoe_Dagger_SpecialEx_Fire"] = "_Special",
	["Melinoe_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Dagger_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Dagger_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Cast_Fire"] = "_Special",
	["Melinoe_Dagger_Cast_Fire"] = "_Special",
	["Melinoe_Dagger_Cast_Fire2"] = "_Special",
	["Melinoe_Cast_Fire_Quick"] = "_Special",
	["Melinoe_Dagger_Cast_Fire_Quick"] = "_Special",
	["Melinoe_Dagger_Cast_QuickCompleteFire"] = "_Special",
	["Melinoe_Cast_End"] = "_Idle",
	["Melinoe_Dagger_Cast_End"] = "_Idle",
	["Melinoe_CrossCast_Start"] = "_Special",
	["Melinoe_Dagger_CrossCast_Start"] = "_Special",
	["Melinoe_ForwardCast_Unequip"] = "_Idle",
	["Melinoe_Dagger_ForwardCast_Unequip"] = "_Idle",
	["MelinoeInteract"] = "_Interact",
	["MelinoeInteractWeaponless"] = "_Interact",
	["Melinoe_Dagger_Interact"] = "_Interact",
	["Melinoe_Dagger_InteractUnequip"] = "_Interact",
	["Melinoe_Dagger_Equip"] = "_Interact",
	["Melinoe_Dagger_Unequip"] = "_Idle",
	["Melinoe_InteractToEquip"] = "_Interact",
	["MelinoeBoonPreInteract"] = "_Interact",
	["MelinoeBoonInteract"] = "_Interact",
	["MelinoeBoonInteractLoop"] = "_Idle",
	["MelinoeBoonInteractPowerUp"] = "_Interact",
	["MelinoeBoonInteractPowerUpCancellable"] = "_Interact",
	["MelinoeIdlePostInteract"] = "_Idle",
	["MelinoeDeathReEnter"] = "_Idle",
	["MelinoeDeathReEnterHeadUp"] = "_Idle",
	["MelinoeDeathReEnterToIdle"] = "_Idle",
	["MelinoeDeathReEnterToIdleCancelable"] = "_Idle",
	["Melinoe_DeathHover_Start"] = "_Idle",
	["MelinoeCrossCastAnticReverse"] = "_Idle",
	["MelinoeEquip"] = "_Interact",
	["Melinoe_Drop_Exit_Start"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_FireLoop"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_End"] = "_Idle",
	["Melinoe_Drop_Entrance_Fire"] = "_Special",
	["Melinoe_Drop_Entrance_Fire_NoEquip"] = "_Special",
	["Melinoe_HeroLanding"] = "_Idle",
	["Melinoe_Combat_Return_ReEnter"] = "_Idle",
	["Melinoe_Witchcraft_Start"] = "_SpecialCharge",
	["Melinoe_Witchcraft_End"] = "_Idle",
	["MelinoeSpellCharge"] = "_SpecialCharge",
	["MelinoeSpellMovingCharge"] = "_SpecialCharge",
	["MelinoeSpellFire"] = "_Special",
	["MelinoeSpellFireHold"] = "_SpecialCharge",
	["MelinoeSpellFireHoldFrame"] = "_SpecialCharge",
	["MelinoeSpellFireCancellable"] = "_Special",
	["MelinoeSpellMovingFire"] = "_Special",
	["MelinoeSpellFireReturn"] = "_Idle",
	["MelinoeSpellMovingReturnToIdle"] = "_Idle",
	["MelinoeSpellStanding"] = "_Idle",
}

local ROOK_ANIM_TARGETS = {
	["MelinoeIdle"] = "_Idle",
	["MelinoeActionIdle"] = "_Idle",
	["Melinoe_Axe_Idle"] = "_Idle",
	["MelinoeStart"] = "_Run",
	["Melinoe_Axe_Run_Start"] = "_Run",
	["MelinoeRun"] = "_Run",
	["Melinoe_Axe_Run_FireLoop"] = "_Run",
	["MelinoeSprint"] = "_Run",
	["Melinoe_Axe_Sprint_FireLoop"] = "_Run",
	["MelinoeStop"] = "_Idle",
	["Melinoe_Axe_Run_End"] = "_Idle",
	["MelinoeDashStart"] = "_Dash",
	["Melinoe_Axe_Dash_Start"] = "_Dash",
	["MelinoeDash"] = "_Dash",
	["Melinoe_Axe_Dash_Fire"] = "_Dash",
	["Melinoe_Axe_Dash_End1"] = "_Idle",
	["Melinoe_Axe_Dash_End2"] = "_Idle",
	["MelinoeGetHit"] = "_Idle",
	["Melinoe_GetHit_LastStand"] = "_Idle",
	["Melinoe_Axe_Turn_180"] = "_Run",
	["Melinoe_Axe_Turn_E90"] = "_Run",
	["Melinoe_Axe_Turn_W90"] = "_Run",
	["Melinoe_Axe_SprintTurn_180"] = "_Run",
	["Melinoe_Axe_SprintTurn_E90"] = "_Run",
	["Melinoe_Axe_SprintTurn_W90"] = "_Run",
	["Melinoe_Axe_Attack1_Start"] = "_Idle",
	["Melinoe_Axe_Attack1_Fire"] = "_Attack1",
	["Melinoe_Axe_Attack1_End"] = "_Idle",
	["Melinoe_Axe_Attack2_Start"] = "_Idle",
	["Melinoe_Axe_Attack2_Fire"] = "_Attack2",
	["Melinoe_Axe_Attack2_End"] = "_Idle",
	["Melinoe_Axe_Attack3_Start"] = "_Idle",
	["Melinoe_Axe_Attack3_Fire"] = "_Attack1",
	["Melinoe_Axe_Attack3_End"] = "_Idle",
	["Melinoe_Axe_Attack4_Start"] = "_Idle",
	["Melinoe_Axe_Attack4_Fire"] = "_Attack3",
	["Melinoe_Axe_Attack4_End"] = "_Idle",
	["Melinoe_Axe_AttackEx1_Start"] = "_SpecialCharge",
	["Melinoe_Axe_AttackEx1_Fire"] = "_AttackEx",
	["Melinoe_Axe_AttackEx1_FireLoop"] = "_AttackEx",
	["Melinoe_Axe_AttackEx1_Fire_Slow"] = "_AttackEx",
	["Melinoe_Axe_AttackEx1_FireLoop_Slow"] = "_AttackEx",
	["Melinoe_Axe_AttackEx1_Cancel"] = "_Idle",
	["Melinoe_Axe_AttackEx1_End"] = "_Idle",
	["Melinoe_Axe_Special1_Start"] = "_SpecialCharge",
	["Melinoe_Axe_Special1_Fire"] = "_Special",
	["Melinoe_Axe_Special1_FireLoop"] = "_Special",
	["Melinoe_Axe_Special1_End"] = "_Idle",
	["Melinoe_Axe_SpecialEx1_Start"] = "_SpecialCharge",
	["Melinoe_Axe_SpecialEx1_Start_Fast"] = "_SpecialCharge",
	["Melinoe_Axe_SpecialEx1_Fire"] = "_Special",
	["Melinoe_Axe_SpecialEx1_Fire_Fast"] = "_Special",
	["Melinoe_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Axe_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Axe_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Cast_Fire"] = "_Special",
	["Melinoe_Axe_Cast_Fire"] = "_Special",
	["Melinoe_Axe_Cast_Fire2"] = "_Special",
	["Melinoe_Cast_Fire_Quick"] = "_Special",
	["Melinoe_Axe_Cast_Fire_Quick"] = "_Special",
	["Melinoe_Axe_Cast_QuickCompleteFire"] = "_Special",
	["Melinoe_Cast_End"] = "_Idle",
	["Melinoe_Axe_Cast_End"] = "_Idle",
	["Melinoe_CrossCast_Start"] = "_Special",
	["Melinoe_Axe_CrossCast_Start"] = "_Special",
	["Melinoe_ForwardCast_Unequip"] = "_Idle",
	["Melinoe_Axe_ForwardCast_Unequip"] = "_Idle",
	["MelinoeInteract"] = "_Interact",
	["MelinoeInteractWeaponless"] = "_Interact",
	["Melinoe_Axe_Interact"] = "_Interact",
	["Melinoe_Axe_InteractUnequip"] = "_Interact",
	["Melinoe_Axe_Equip"] = "_Interact",
	["Melinoe_Axe_Unequip"] = "_Idle",
	["Melinoe_Axe_GetHit"] = "_Idle",
	["Melinoe_Axe_GetHit_LastStand"] = "_Idle",
	["Melinoe_InteractToEquip"] = "_Interact",
	["MelinoeBoonPreInteract"] = "_Interact",
	["MelinoeBoonInteract"] = "_Interact",
	["MelinoeBoonInteractLoop"] = "_Idle",
	["MelinoeBoonInteractPowerUp"] = "_Interact",
	["MelinoeBoonInteractPowerUpCancellable"] = "_Interact",
	["MelinoeIdlePostInteract"] = "_Idle",
	["MelinoeDeathReEnter"] = "_Idle",
	["MelinoeDeathReEnterHeadUp"] = "_Idle",
	["MelinoeDeathReEnterToIdle"] = "_Idle",
	["MelinoeDeathReEnterToIdleCancelable"] = "_Idle",
	["Melinoe_DeathHover_Start"] = "_Idle",
	["MelinoeCrossCastAnticReverse"] = "_Idle",
	["MelinoeEquip"] = "_Interact",
	["Melinoe_Drop_Exit_Start"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_FireLoop"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_End"] = "_Idle",
	["Melinoe_Drop_Entrance_Fire"] = "_Special",
	["Melinoe_Drop_Entrance_Fire_NoEquip"] = "_Special",
	["Melinoe_HeroLanding"] = "_Idle",
	["Melinoe_Combat_Return_ReEnter"] = "_Idle",
	["Melinoe_Witchcraft_Start"] = "_SpecialCharge",
	["Melinoe_Witchcraft_End"] = "_Idle",
	["MelinoeSpellCharge"] = "_SpecialCharge",
	["MelinoeSpellMovingCharge"] = "_SpecialCharge",
	["MelinoeSpellFire"] = "_Special",
	["MelinoeSpellFireHold"] = "_SpecialCharge",
	["MelinoeSpellFireHoldFrame"] = "_SpecialCharge",
	["MelinoeSpellFireCancellable"] = "_Special",
	["MelinoeSpellMovingFire"] = "_Special",
	["MelinoeSpellFireReturn"] = "_Idle",
	["MelinoeSpellMovingReturnToIdle"] = "_Idle",
	["MelinoeSpellStanding"] = "_Idle",
}

local SPECTER_ANIM_TARGETS = {
	["MelinoeIdle"] = "_Idle",
	["MelinoeActionIdle"] = "_Idle",
	["Melinoe_Torch_Idle"] = "_Idle",
	["MelinoeStart"] = "_Run",
	["Melinoe_Torch_Run_Start"] = "_Run",
	["MelinoeRun"] = "_Run",
	["Melinoe_Torch_Run_FireLoop"] = "_Run",
	["MelinoeSprint"] = "_Run",
	["Melinoe_Torch_Sprint_FireLoop"] = "_Run",
	["MelinoeStop"] = "_Idle",
	["Melinoe_Torch_Run_End"] = "_Idle",
	["MelinoeDashStart"] = "_Dash",
	["Melinoe_Torch_Dash_Start"] = "_Dash",
	["MelinoeDash"] = "_Dash",
	["Melinoe_Torch_Dash_Fire"] = "_Dash",
	["Melinoe_Torch_Dash_End1"] = "_Idle",
	["Melinoe_Torch_Dash_End2"] = "_Idle",
	["MelinoeGetHit"] = "_Idle",
	["Melinoe_GetHit_LastStand"] = "_Idle",
	["Melinoe_Torch_Turn_180"] = "_Run",
	["Melinoe_Torch_Turn_E90"] = "_Run",
	["Melinoe_Torch_Turn_W90"] = "_Run",
	["Melinoe_Torch_SprintTurn_180"] = "_Run",
	["Melinoe_Torch_SprintTurn_E90"] = "_Run",
	["Melinoe_Torch_SprintTurn_W90"] = "_Run",
	["Melinoe_Torch_Attack1_StartSequence"] = "_Idle",
	["Melinoe_Torch_Attack1_Start"] = "_Idle",
	["Melinoe_Torch_Attack1_Fire"] = "_Attack1",
	["Melinoe_Torch_Attack2_Start"] = "_Idle",
	["Melinoe_Torch_Attack2_Fire"] = "_Attack2",
	["Melinoe_Torch_Attack3_Start"] = "_Idle",
	["Melinoe_Torch_Attack3_Fire"] = "_Attack3",
	["Melinoe_Torch_Attack4_Start"] = "_SpecialCharge",
	["Melinoe_Torch_Attack4_Fire"] = "_AttackEx",
	["Melinoe_Torch_Attack4_FireSingle"] = "_AttackEx",
	["Melinoe_Torch_Attack5_Start"] = "_Idle",
	["Melinoe_Torch_Attack5_Fire"] = "_Attack1",
	["Melinoe_Torch_Attack_EndSequence"] = "_Idle",
	["Melinoe_Torch_Special1_Start"] = "_SpecialCharge",
	["Melinoe_Torch_Special1_StartLoop"] = "_SpecialCharge",
	["Melinoe_Torch_Special1_Fire"] = "_Special",
	["Melinoe_Torch_Special1_End"] = "_Idle",
	["Melinoe_Torch_Special1Ex_Fire"] = "_Special",
	["Melinoe_Torch_Special1Ex_End"] = "_Idle",
	["Melinoe_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Torch_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Torch_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Cast_Fire"] = "_Special",
	["Melinoe_Torch_Cast_Fire"] = "_Special",
	["Melinoe_Torch_Cast_Fire2"] = "_Special",
	["Melinoe_Cast_Fire_Quick"] = "_Special",
	["Melinoe_Torch_Cast_Fire_Quick"] = "_Special",
	["Melinoe_Torch_Cast_QuickCompleteFire"] = "_Special",
	["Melinoe_Cast_End"] = "_Idle",
	["Melinoe_Torch_Cast_End"] = "_Idle",
	["Melinoe_CrossCast_Start"] = "_Special",
	["Melinoe_Torch_CrossCast_Start"] = "_Special",
	["Melinoe_ForwardCast_Unequip"] = "_Idle",
	["Melinoe_Torch_ForwardCast_Unequip"] = "_Idle",
	["MelinoeInteract"] = "_Interact",
	["MelinoeInteractWeaponless"] = "_Interact",
	["Melinoe_Torch_Interact"] = "_Interact",
	["Melinoe_Torch_InteractUnequip"] = "_Interact",
	["Melinoe_Torch_Equip"] = "_Interact",
	["Melinoe_Torch_Unequip"] = "_Idle",
	["Melinoe_Torch_GetHit"] = "_Idle",
	["Melinoe_Torch_GetHit_LastStand"] = "_Idle",
	["Melinoe_InteractToEquip"] = "_Interact",
	["MelinoeBoonPreInteract"] = "_Interact",
	["MelinoeBoonInteract"] = "_Interact",
	["MelinoeBoonInteractLoop"] = "_Idle",
	["MelinoeBoonInteractPowerUp"] = "_Interact",
	["MelinoeBoonInteractPowerUpCancellable"] = "_Interact",
	["MelinoeIdlePostInteract"] = "_Idle",
	["MelinoeDeathReEnter"] = "_Idle",
	["MelinoeDeathReEnterHeadUp"] = "_Idle",
	["MelinoeDeathReEnterToIdle"] = "_Idle",
	["MelinoeDeathReEnterToIdleCancelable"] = "_Idle",
	["Melinoe_DeathHover_Start"] = "_Idle",
	["MelinoeCrossCastAnticReverse"] = "_Idle",
	["MelinoeEquip"] = "_Interact",
	["Melinoe_Drop_Exit_Start"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_FireLoop"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_End"] = "_Idle",
	["Melinoe_Drop_Entrance_Fire"] = "_Special",
	["Melinoe_Drop_Entrance_Fire_NoEquip"] = "_Special",
	["Melinoe_HeroLanding"] = "_Idle",
	["Melinoe_Combat_Return_ReEnter"] = "_Idle",
	["Melinoe_Witchcraft_Start"] = "_SpecialCharge",
	["Melinoe_Witchcraft_End"] = "_Idle",
	["MelinoeSpellCharge"] = "_SpecialCharge",
	["MelinoeSpellMovingCharge"] = "_SpecialCharge",
	["MelinoeSpellFire"] = "_Special",
	["MelinoeSpellFireHold"] = "_SpecialCharge",
	["MelinoeSpellFireHoldFrame"] = "_SpecialCharge",
	["MelinoeSpellFireCancellable"] = "_Special",
	["MelinoeSpellMovingFire"] = "_Special",
	["MelinoeSpellFireReturn"] = "_Idle",
	["MelinoeSpellMovingReturnToIdle"] = "_Idle",
	["MelinoeSpellStanding"] = "_Idle",
}

local ASPECT_TO_PREFIX = {
	StaffMonkAspect = "Monk_Player",
	StaffMonkTomeAspect = "Monk_Tome_Player",
	StaffMonkChimesAspect = "Monk_Chimes_Player",
	StaffMonkMaceAspect = "Monk_Mace_Player",
}

local VIGILANTE_ASPECT_TO_PREFIX = {
	DaggerVigilanteSwordAspect = "Vigilante_Sword_Player",
	DaggerVigilanteBoStaffAspect = "Vigilante_BoStaff_Player",
	DaggerVigilanteChakramsAspect = "Vigilante_Chakrams_Player",
	DaggerVigilanteBowAspect = "Vigilante_Bow_Player",
}

local ROOK_ASPECT_TO_PREFIX = {
	AxeRookHalberdAspect = "Rook_Halberd_Player",
	AxeRookGauntletsAspect = "Rook_Gauntlets_Player",
	AxeRookGreatHammerAspect = "Rook_GreatHammer_Player",
	AxeRookHandCannonAspect = "Rook_HandCannon_Player",
}

local SPECTER_ASPECT_TO_PREFIX = {
	TorchSpecterArcaneOrbAspect = "Specter_ArcaneOrb_Player",
	TorchSpecterClawsAspect = "Specter_Claws_Player",
	TorchSpecterScytheAspect = "Specter_Scythe_Player",
	TorchSpecterArcaneBladeAspect = "Specter_ArcaneBlade_Player",
}

local SWORN_ASPECTS = {}
local function register_sworn_aspects(prefixMap, modelName, targetTable)
	for aspectName, prefix in pairs(prefixMap) do
		SWORN_ASPECTS[aspectName] = {
			name = aspectName,
			prefix = prefix,
			model = modelName,
			targets = targetTable,
		}
	end
end
register_sworn_aspects(ASPECT_TO_PREFIX, "Monk_Mesh", MONK_ANIM_TARGETS)
register_sworn_aspects(VIGILANTE_ASPECT_TO_PREFIX, "Vigilante_Mesh", VIGILANTE_ANIM_TARGETS)
register_sworn_aspects(ROOK_ASPECT_TO_PREFIX, "Rook_Mesh", ROOK_ANIM_TARGETS)
register_sworn_aspects(SPECTER_ASPECT_TO_PREFIX, "Specter_Mesh", SPECTER_ANIM_TARGETS)

local activeSworn = nil
local isApplyingSworn = false
local pendingWeaponKitName = nil
local isSelectingAspect = false
local packagesLoadedRoom = nil

local function get_current_room_key()
	if game.CurrentRun and game.CurrentRun.CurrentRoom and game.CurrentRun.CurrentRoom.Name then
		return game.CurrentRun.CurrentRoom.Name
	end
	return "__hub"
end

local function load_monk_packages()
	game.LoadPackages({
		Names = {
			"JarlUlsfark-SWORNConstructs_MonkWeapons",
			"JarlUlsfark-SWORNConstructs_VigilanteWeapons",
			"JarlUlsfark-SWORNConstructs_RookWeapons",
			"JarlUlsfark-SWORNConstructs_SpecterWeapons",
			"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			"JarlUlsfark-SWORNConstructs_BiomeCornwallTownship",
			"JarlUlsfark-SWORNConstructs_BiomeDeepHarbor",
			"JarlUlsfark-SWORNConstructs_BiomeCamelot",
			"JarlUlsfark-SWORNConstructs_BossPercival",
			"JarlUlsfark-SWORNConstructs_BossGawain",
			"JarlUlsfark-SWORNConstructs_BossLadyKay",
			"JarlUlsfark-SWORNConstructs_BossDagonet",
			"JarlUlsfark-SWORNConstructs_BossKingArthur",
			"JarlUlsfark-SWORNConstructs_BossDragonArthur",
			"JarlUlsfark-SWORNConstructs_BossMorgana",
			"JarlUlsfark-SWORNConstructs_BossBedivere",
			"JarlUlsfark-SWORNConstructs_BossAgravain",
			"JarlUlsfark-SWORNConstructs_Challenges",
			"Monk_Base_Albedo",
			"Monk_MagicStaff_Albedo",
			"Monk_Tome_Albedo",
			"Monk_Chimes_Albedo",
			"Monk_Mace_Albedo",
			"Vigilante_Base_Albedo",
			"Vigilante_Sword_Albedo",
			"Vigilante_BoStaff_Albedo",
			"Vigilante_Chakrams_Albedo",
			"Vigilante_Bow_Albedo",
			"Rook_Base_Albedo",
			"Rook_Halberd_Albedo",
			"Rook_Gauntlets_Albedo",
			"Rook_GreatHammer_Albedo",
			"Rook_HandCannon_Albedo",
			"Specter_Base_Albedo",
			"Specter_ArcaneOrb_Albedo",
			"Specter_Claws_Albedo",
			"Specter_Scythe_Albedo",
			"Specter_ArcaneBlade_Albedo",
		},
	})
end

local function ensure_monk_packages_loaded(force)
	local roomKey = get_current_room_key()
	if not force and packagesLoadedRoom == roomKey then
		return
	end
	load_monk_packages()
	packagesLoadedRoom = roomKey
end

local function restore_base_weapon_swaps()
	if not game.CurrentRun or not game.CurrentRun.Hero or not game.CurrentRun.Hero.Weapons then
		return
	end
	for weaponName, _ in pairs(game.CurrentRun.Hero.Weapons) do
		local weaponData = game.GetWeaponData(game.CurrentRun.Hero, weaponName)
		if weaponData ~= nil and weaponData.SwapAnimations ~= nil then
			for fromAnim, toAnim in pairs(weaponData.SwapAnimations) do
				game.SwapAnimation({ Name = fromAnim, DestinationName = toAnim })
			end
		end
	end
end

local function reverse_sworn_swaps(targets)
	if not targets then
		return
	end
	for fromAnim, _ in pairs(targets) do
		game.SwapAnimation({ Name = fromAnim, Reverse = true })
	end
end

local function is_other_custom_hero_active()
	if not game.HeroHasTrait then
		return false
	end
	return game.HeroHasTrait("ChronosAspect") or game.HeroHasTrait("NemesisAspect")
end

local function clear_sworn_variant(fallbackTargets, skipSetIdle)
	isApplyingSworn = true
	local targetsToReverse = (activeSworn and activeSworn.targets) or fallbackTargets
	if targetsToReverse ~= nil then
		reverse_sworn_swaps(targetsToReverse)
	end
	activeSworn = nil
	if game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId then
		local heroId = game.CurrentRun.Hero.ObjectId
		restore_base_weapon_swaps()
		if not is_other_custom_hero_active() then
			game.SetThingProperty({ Property = "GrannyModel", Value = "Melinoe_Mesh", DestinationId = heroId })
			game.SetThingProperty({ Property = "Graphic", Value = "LaurelCindersSpawner", DestinationId = heroId })
			game.SetUnitProperty({ Property = "StartGraphic", Value = "MelinoeStart", DestinationId = heroId })
			game.SetUnitProperty({ Property = "MoveGraphic", Value = "MelinoeRun", DestinationId = heroId })
			game.SetUnitProperty({ Property = "StopGraphic", Value = "MelinoeStop", DestinationId = heroId })
			if not skipSetIdle then
				game.SetAnimation({ Name = "MelinoeIdle", DestinationId = heroId })
			end
		end
	end
	isApplyingSworn = false
end

local function get_active_sworn_spec()
	if not game.CurrentRun or not game.CurrentRun.Hero then
		return nil
	end
	for aspectName, spec in pairs(SWORN_ASPECTS) do
		if game.HeroHasTrait(aspectName) then
			return spec
		end
	end
	return nil
end

local function get_weapon_last_sworn_spec(weaponName)
	if not weaponName or not game.GameState or not game.GameState.LastWeaponUpgradeName then
		return nil
	end
	local lastAspect = game.GameState.LastWeaponUpgradeName[weaponName]
	if lastAspect ~= nil then
		return SWORN_ASPECTS[lastAspect]
	end
	return nil
end

local apply_sworn_spec
local reassertToken = 0

local function schedule_swap_reassert(expectedPrefix)
	reassertToken = reassertToken + 1
	local myToken = reassertToken
	if game.thread and game.wait then
		game.thread(function()
			game.wait(0.25)
			if myToken ~= reassertToken or isApplyingSworn or isSelectingAspect then
				return
			end
			local spec = get_active_sworn_spec()
			if spec ~= nil and spec.prefix == expectedPrefix then
				apply_sworn_spec(spec, { swapsOnly = true })
			end
		end)
	end
end

apply_sworn_spec = function(spec, opts)
	if not spec or not game.CurrentRun or not game.CurrentRun.Hero or not game.CurrentRun.Hero.ObjectId then
		return
	end
	opts = opts or {}
	local heroId = game.CurrentRun.Hero.ObjectId
	ensure_monk_packages_loaded(false)
	isApplyingSworn = true
	if activeSworn ~= nil and activeSworn.targets ~= spec.targets then
		reverse_sworn_swaps(activeSworn.targets)
	end
	for fromAnim, suffix in pairs(spec.targets) do
		game.SwapAnimation({ Name = fromAnim, DestinationName = spec.prefix .. suffix })
	end
	if not opts.swapsOnly then
		-- Always re-apply model, graphics, and idle because other hero mods
		-- (e.g. MelinoeCallsForAid) reset Melinoe defaults during EquipWeaponUpgrade.
		game.SetThingProperty({ Property = "GrannyModel", Value = spec.model, DestinationId = heroId })
		game.SetThingProperty({ Property = "Graphic", Value = spec.prefix .. "_Idle", DestinationId = heroId })
		game.SetUnitProperty({ Property = "StartGraphic", Value = spec.prefix .. "_Run", DestinationId = heroId })
		game.SetUnitProperty({ Property = "MoveGraphic", Value = spec.prefix .. "_Run", DestinationId = heroId })
		game.SetUnitProperty({ Property = "StopGraphic", Value = spec.prefix .. "_Idle", DestinationId = heroId })
		game.SetAnimation({ Name = spec.prefix .. "_Idle", DestinationId = heroId })
		schedule_swap_reassert(spec.prefix)
	end
	activeSworn = {
		heroId = heroId,
		prefix = spec.prefix,
		model = spec.model,
		targets = spec.targets,
	}
	isApplyingSworn = false
end

local function sync_sworn_variant(opts)
	if isApplyingSworn then
		return
	end
	local spec = get_active_sworn_spec()
	if spec ~= nil then
		apply_sworn_spec(spec, opts)
	elseif activeSworn ~= nil then
		clear_sworn_variant(nil, false)
	end
end

local function run_setup_aspect(aspectName)
	if isSelectingAspect or isApplyingSworn then
		return
	end
	apply_sworn_spec(SWORN_ASPECTS[aspectName], {})
end

local function run_end_aspect(targets)
	if pendingWeaponKitName ~= nil or isSelectingAspect or isApplyingSworn then
		return
	end
	clear_sworn_variant(targets, false)
end

function game.SetupMonkAspect()
	run_setup_aspect("StaffMonkAspect")
end

function game.SetupMonkTomeAspect()
	run_setup_aspect("StaffMonkTomeAspect")
end

function game.SetupMonkChimesAspect()
	run_setup_aspect("StaffMonkChimesAspect")
end

function game.SetupMonkMaceAspect()
	run_setup_aspect("StaffMonkMaceAspect")
end

function game.EndMonkAspect()
	run_end_aspect(MONK_ANIM_TARGETS)
end

function game.SetupVigilanteSwordAspect()
	run_setup_aspect("DaggerVigilanteSwordAspect")
end

function game.SetupVigilanteBoStaffAspect()
	run_setup_aspect("DaggerVigilanteBoStaffAspect")
end

function game.SetupVigilanteChakramsAspect()
	run_setup_aspect("DaggerVigilanteChakramsAspect")
end

function game.SetupVigilanteBowAspect()
	run_setup_aspect("DaggerVigilanteBowAspect")
end

function game.EndVigilanteAspect()
	run_end_aspect(VIGILANTE_ANIM_TARGETS)
end

function game.SetupRookHalberdAspect()
	run_setup_aspect("AxeRookHalberdAspect")
end

function game.SetupRookGauntletsAspect()
	run_setup_aspect("AxeRookGauntletsAspect")
end

function game.SetupRookGreatHammerAspect()
	run_setup_aspect("AxeRookGreatHammerAspect")
end

function game.SetupRookHandCannonAspect()
	run_setup_aspect("AxeRookHandCannonAspect")
end

function game.EndRookAspect()
	run_end_aspect(ROOK_ANIM_TARGETS)
end

function game.SetupSpecterArcaneOrbAspect()
	run_setup_aspect("TorchSpecterArcaneOrbAspect")
end

function game.SetupSpecterClawsAspect()
	run_setup_aspect("TorchSpecterClawsAspect")
end

function game.SetupSpecterScytheAspect()
	run_setup_aspect("TorchSpecterScytheAspect")
end

function game.SetupSpecterArcaneBladeAspect()
	run_setup_aspect("TorchSpecterArcaneBladeAspect")
end

function game.EndSpecterAspect()
	run_end_aspect(SPECTER_ANIM_TARGETS)
end

modutil.mod.Path.Wrap("OpenWeaponUpgradeScreen", function(base, args)
	ensure_monk_packages_loaded(false)
	return base(args)
end)

modutil.mod.Path.Wrap("OpenWeaponShopScreen", function(base, args)
	ensure_monk_packages_loaded(false)
	return base(args)
end)

modutil.mod.Path.Wrap("SetupMap", function(base, ...)
	packagesLoadedRoom = nil
	activeSworn = nil
	pendingWeaponKitName = nil
	isSelectingAspect = false
	ensure_monk_packages_loaded(true)
	return base(...)
end)

modutil.mod.Path.Wrap("StartNewRun", function(base, prevRun, args)
	local run = base(prevRun, args)
	if run and run.Hero and run.Hero.Weapons then
		local restoreSets = {
			{ weapon = "WeaponStaffSwing", map = ASPECT_TO_PREFIX },
			{ weapon = "WeaponDagger", map = VIGILANTE_ASPECT_TO_PREFIX },
			{ weapon = "WeaponAxe", map = ROOK_ASPECT_TO_PREFIX },
			{ weapon = "WeaponTorch", map = SPECTER_ASPECT_TO_PREFIX },
		}
		for _, entry in ipairs(restoreSets) do
			if entry.map and run.Hero.Weapons[entry.weapon] then
				local lastAspect = game.GameState and game.GameState.LastWeaponUpgradeName and game.GameState.LastWeaponUpgradeName[entry.weapon]
				if lastAspect and entry.map[lastAspect] and not game.HeroHasTrait(lastAspect) then
					local numRanks = game.GetWeaponUpgradeLevel(lastAspect)
					local rarity = game.TraitRarityData.WeaponRarityUpgradeOrder[numRanks]
					game.AddTraitToHero({
						SkipNewTraitHighlight = true,
						SkipUIUpdate = true,
						TraitName = lastAspect,
						Rarity = rarity,
					})
					if game.WeaponData and game.WeaponData[entry.weapon] and game.WeaponData[entry.weapon].DummyTraitName then
						game.RemoveTrait(run.Hero, game.WeaponData[entry.weapon].DummyTraitName)
					end
				end
			end
		end
	end
	return run
end)

local lateWrapsRegistered = false

function RegisterSwornLateWraps()
	if lateWrapsRegistered then
		return
	end
	lateWrapsRegistered = true

	modutil.mod.Path.Wrap("PickupWeaponKit", function(base, weaponKit, args)
		pendingWeaponKitName = weaponKit and weaponKit.Name
		local ok, ret = pcall(base, weaponKit, args)
		pendingWeaponKitName = nil
		if not ok then
			error(ret)
		end
		sync_sworn_variant({})
		return ret
	end)

	modutil.mod.Path.Wrap("SelectWeaponUpgrade", function(base, screen, weaponName, traitData)
		isSelectingAspect = true
		local ok, ret = pcall(base, screen, weaponName, traitData)
		isSelectingAspect = false
		if not ok then
			error(ret)
		end
		sync_sworn_variant({})
		return ret
	end)

	modutil.mod.Path.Wrap("EquipWeaponUpgrade", function(base, hero, args)
		local ret = base(hero, args)
		if not isSelectingAspect and not isApplyingSworn then
			sync_sworn_variant({})
		end
		return ret
	end)

	modutil.mod.Path.Wrap("SetupHeroObject", function(base, room, applyLuaUpgrades)
		local ret = base(room, applyLuaUpgrades)
		sync_sworn_variant({})
		return ret
	end)

	modutil.mod.Path.Wrap("HandleWeaponAnimSwaps", function(base, ...)
		local ret = base(...)
		if isApplyingSworn or isSelectingAspect then
			return ret
		end
		if pendingWeaponKitName ~= nil then
			local targetSpec = get_weapon_last_sworn_spec(pendingWeaponKitName)
			if targetSpec ~= nil then
				apply_sworn_spec(targetSpec, {})
			elseif activeSworn ~= nil then
				clear_sworn_variant(nil, false)
			end
		else
			local spec = get_active_sworn_spec()
			if spec ~= nil then
				apply_sworn_spec(spec, { swapsOnly = true })
			end
		end
		return ret
	end)
end

if mod ~= nil then
	mod.RegisterSwornLateWraps = RegisterSwornLateWraps
end
if public ~= nil then
	public.RegisterSwornLateWraps = RegisterSwornLateWraps
end
