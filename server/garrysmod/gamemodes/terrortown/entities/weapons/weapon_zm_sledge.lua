AddCSLuaFile()

SWEP.HoldType              = "crossbow"

if CLIENT then
   SWEP.PrintName          = "H.U.G.E-249"
   SWEP.Slot               = 2

   SWEP.ViewModelFlip      = false

   SWEP.Icon               = "vgui/ttt/icon_m249"
   SWEP.IconLetter         = "z"
end

SWEP.Base                  = "weapon_tttbase"

SWEP.Spawnable             = true
SWEP.AutoSpawnable         = true

SWEP.Kind                  = WEAPON_HEAVY
SWEP.WeaponID              = AMMO_M249

SWEP.Primary.Damage        = 2
SWEP.Primary.Delay         = 0.0275
SWEP.Primary.Cone          = 0.0475
SWEP.Primary.ClipSize      = 200
SWEP.Primary.ClipMax       = 600
SWEP.Primary.DefaultClip   = 400
SWEP.Primary.Automatic     = true
SWEP.Primary.Ammo          = "smg1"
SWEP.Primary.Recoil        = 0.6
SWEP.Primary.Sound         = Sound("Weapon_m249.Single")
SWEP.AmmoEnt             = "item_ammo_smg1_ttt"
SWEP.DamageType            = "True"

SWEP.ViewModel             = "models/weapons/v_mach_m249para.mdl"
SWEP.WorldModel            = "models/weapons/w_mach_m249para.mdl"

SWEP.HeadshotMultiplier    = 2

SWEP.IronSightsPos         = Vector( -4.4, -3, 2 )
SWEP.IronSightsAng         = Vector(0, 0, 0)

local StealDuration = 3
local StealPercent = .015
local HitPlayers = {} -- List of players that have been hit, incremented by FixatedMulti to increase damage taken by said player
local HitTimers = {} -- Contains the last time at which each player was hit, used to reset multiplier if player hasn't been hit in FixatedDuration amount of time

function SWEP:PrimaryAttack(worldsnd)

   self:SetNextSecondaryFire( CurTime() + self.Primary.Delay )
   self:SetNextPrimaryFire( CurTime() + self.Primary.Delay )

   if not self:CanPrimaryAttack() then return end

   local ply = self:GetOwner()
	if !IsValid(ply) then
		return
	end

   if not worldsnd then
      self:EmitSound( self.Primary.Sound, self.Primary.SoundLevel )
   elseif SERVER then
      sound.Play(self.Primary.Sound, self:GetPos(), self.Primary.SoundLevel)
   end

   self:ShootBullet( self.Primary.Damage, self.Primary.Recoil, self.Primary.NumShots, self:GetPrimaryCone() )

   self:TakePrimaryAmmo( 1 )

   local owner = self:GetOwner()
   if not IsValid(owner) or owner:IsNPC() or (not owner.ViewPunch) then return end

   owner:ViewPunch( Angle( util.SharedRandom(self:GetClass(),-0.2,-0.1,0) * self.Primary.Recoil, util.SharedRandom(self:GetClass(),-0.1,0.1,1) * self.Primary.Recoil, 0 ) )
end

hook.Add("ScalePlayerDamage", "StealDamageScaling", function(target, hitgroup, dmginfo)
   if
      not IsValid(dmginfo:GetAttacker())
      or not dmginfo:GetAttacker():IsPlayer()
      or not IsValid(dmginfo:GetAttacker():GetActiveWeapon())
   then
      return
   end

   local targetweapon = target:GetActiveWeapon()
   local attackerweapon = dmginfo:GetAttacker():GetActiveWeapon()

   --victim damage calc
   if targetweapon:GetClass() == "weapon_zm_sledge" then
      if HitPlayers[dmginfo:GetAttacker()] != nil then
         dmginfo:ScaleDamage(1 - HitPlayers[dmginfo:GetAttacker()])
      else
         dmginfo:ScaleDamage(1)
      end
   end
   --attacker damage calc
   if attackerweapon:GetClass() == "weapon_zm_sledge" then
      if HitPlayers[dmginfo:GetAttacker()] != nil then
         dmginfo:ScaleDamage(1 + HitPlayers[dmginfo:GetAttacker()])
      else
         dmginfo:ScaleDamage(1)
      end
   end
end)

hook.Add("PostEntityTakeDamage", "StealTrigger", function(ent, dmginfo, wasDamageTaken)
	if
		not IsValid(dmginfo:GetAttacker())
		or not dmginfo:GetAttacker():IsPlayer()
		or not IsPlayer(ent)
		or not IsValid(dmginfo:GetAttacker():GetActiveWeapon())
		or not GetRoundState() == ROUND_ACTIVE
		or not wasDamageTaken
	then
		return	
	end
 
	local weapon = dmginfo:GetAttacker():GetActiveWeapon()
   local attacker = dmginfo:GetAttacker()

	if weapon:GetClass() == "weapon_zm_sledge" then
      if !IsValid(ent) or !ent:IsPlayer() then
         return
      end

      --checks for decreasing damage of player hit by HUGE
      if HitPlayers[ent] == nil then
         HitPlayers[ent] = 0
      end
      if HitTimers[ent] == nil then
         HitTimers[ent] = CurTime() + StealDuration
      end

      --checks for increasing damage of player using HUGE
      if HitPlayers[attacker] == nil then
         HitPlayers[attacker] = 0
      end
      if HitTimers[attacker] == nil then
         HitTimers[attacker] = CurTime() + StealDuration
      end

      --timer and dmg multiplier for victim
      HitTimers[ent] = CurTime() + StealDuration
      HitPlayers[ent] = HitPlayers[ent] + StealPercent

      --timer and dmg multiplier for attacker
      HitTimers[attacker] = CurTime() + StealDuration
      HitPlayers[attacker] = HitPlayers[attacker] + StealPercent * 2
   end
end)

function SWEP:Think()
   self.BaseClass.Think(self)
   for ply in pairs(HitPlayers) do
      if HitTimers[ply] != nil then
         if CurTime() > HitTimers[ply] then
            HitPlayers[ply] = nil
            HitTimers[ply] = nil
         end
      end
   end
end