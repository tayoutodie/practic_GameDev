#include "LanternGame.h"
#include "Net/UnrealNetwork.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/InputComponent.h"
#include "Components/SphereComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/VerticalBox.h"
#include "Components/ProgressBar.h"
#include "Components/Button.h"
#include "Components/TextBlock.h"
#include "Blueprint/WidgetTree.h"
#include "Engine/DirectionalLight.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/LocalPlayer.h"
#include "Engine/World.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerStart.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "Engine/Texture2D.h"
#include "PaperSprite.h"
#include "PaperSpriteComponent.h"
#include "PaperFlipbook.h"
#include "PaperFlipbookComponent.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "InputAction.h"
#include "InputActionValue.h"
#include "InputMappingContext.h"
#include "InputModifiers.h"
#include "NiagaraFunctionLibrary.h"
#include "NiagaraSystem.h"
#include "Sound/SoundBase.h"
#include "Sound/SoundAttenuation.h"
#include "Kismet/GameplayStatics.h"
#include "TimerManager.h"
#include "EngineUtils.h"

namespace {
template<typename T> T* Asset(const TCHAR* Name)
{
    return LoadObject<T>(nullptr, Name, nullptr, LOAD_NoWarn);
}
void Tint(UStaticMeshComponent* Mesh, FLinearColor Color)
{
    if (Mesh->GetWorld() && Mesh->GetWorld()->GetNetMode()==NM_DedicatedServer) return;
    // Use the Paper2D unlit material, with a solid 1x1 color texture.
    // The preview geometry therefore does not depend on orthographic lighting or exposure.
    if (UMaterialInterface* Unlit = Asset<UMaterialInterface>(TEXT("/Paper2D/MaskedUnlitSpriteMaterial.MaskedUnlitSpriteMaterial")))
    {
        if (UTexture2D* Pixel = UTexture2D::CreateTransient(1, 1, PF_B8G8R8A8))
        {
            Pixel->SRGB = true;
            Pixel->Filter = TF_Nearest;
            FTexture2DMipMap& Mip = Pixel->GetPlatformData()->Mips[0];
            FColor* Data = static_cast<FColor*>(Mip.BulkData.Lock(LOCK_READ_WRITE));
            *Data = Color.ToFColor(true);
            Mip.BulkData.Unlock();
            Pixel->UpdateResource();
            UMaterialInstanceDynamic* Mat = UMaterialInstanceDynamic::Create(Unlit, Mesh);
            Mat->SetTextureParameterValue(TEXT("SpriteTexture"), Pixel);
            Mesh->SetMaterial(0, Mat);
            return;
        }
    }
    // Safe fallback if the plugin material is absent in a particular engine build.
    if (UMaterialInterface* Basic = Asset<UMaterialInterface>(TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial")))
        Mesh->SetMaterial(0, Basic);
    if (UMaterialInstanceDynamic* Mat = Mesh->CreateAndSetMaterialInstanceDynamic(0))
        Mat->SetVectorParameterValue(TEXT("Color"), Color);
}
void Cube(UStaticMeshComponent* Mesh, FVector Scale)
{
    Mesh->SetStaticMesh(Asset<UStaticMesh>(TEXT("/Engine/BasicShapes/Cube.Cube")));
    Mesh->SetRelativeScale3D(Scale);
    Mesh->SetCastShadow(false);
    Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
}
void Platform(UWorld* World, FVector Center, FVector Scale, FLinearColor Color, bool bSolid = true)
{
    FActorSpawnParameters Params;
    Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
    auto* Block = World->SpawnActor<AStaticMeshActor>(Center, FRotator::ZeroRotator, Params);
    if (!Block) return;
    auto* Mesh = Block->GetStaticMeshComponent();
    Mesh->SetMobility(EComponentMobility::Movable);
    Cube(Mesh, Scale);
    Mesh->SetCollisionProfileName(bSolid ? TEXT("BlockAll") : TEXT("NoCollision"));
    Tint(Mesh, Color);
    Mesh->SetMobility(EComponentMobility::Static);
}
void BuildArena(UWorld* W)
{
    const FLinearColor Ground(.12,.65,.68);
    Platform(W,FVector(650,0,-50),FVector(24,2,1),Ground);
    Platform(W,FVector(180,0,120),FVector(2.6,1,.28),Ground);
    Platform(W,FVector(590,0,220),FVector(2.5,1,.28),Ground);
    Platform(W,FVector(1020,0,130),FVector(2.8,1,.28),Ground);
    Platform(W,FVector(1500,0,240),FVector(2.2,1,.28),Ground);
    Platform(W,FVector(-580,0,190),FVector(.5,2,5),Ground);
    Platform(W,FVector(1880,0,190),FVector(.5,2,5),Ground);
    // No full-screen background mesh: never let it occlude playable objects.
    auto* Light = W->SpawnActor<ADirectionalLight>(FVector(0,300,500),FRotator(-35,-90,0));
    if (Light) { Light->GetLightComponent()->SetIntensity(12.f); Light->GetLightComponent()->SetCastShadows(false); }
}
}
ULanternHealth::ULanternHealth(){ SetIsReplicatedByDefault(true); }
void ULanternHealth::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(ULanternHealth, MaxHealth);
    DOREPLIFETIME(ULanternHealth, Current);
}
void ULanternHealth::OnRep_Current()
{
    OnHealthChanged.Broadcast(Current, MaxHealth);
    if (Current <= 0.f) OnDied.Broadcast();
}
void ULanternHealth::BeginPlay()
{
    Super::BeginPlay();
    if (GetOwner()->HasAuthority()) Current = MaxHealth = FMath::Max(1.f, MaxHealth);
    OnHealthChanged.Broadcast(Current, MaxHealth);
}
void ULanternHealth::Damage(float Amount)
{
    if (!GetOwner()->HasAuthority() || Current <= 0.f || !FMath::IsFinite(Amount) || Amount <= 0.f) return;
    Current = FMath::Clamp(Current - Amount, 0.f, MaxHealth);
    OnRep_Current();
}
bool ULanternHealth::Heal(float Amount)
{
    if (!GetOwner()->HasAuthority() || Current <= 0.f || Current >= MaxHealth || Amount <= 0.f) return false;
    Current = FMath::Min(MaxHealth, Current + Amount);
    OnRep_Current();
    return true;
}
ALanternHero::ALanternHero()
{
    PrimaryActorTick.bCanEverTick = true;
    bReplicates = true;
    SetReplicateMovement(true);
    bAlwaysRelevant = false;
    NetCullDistanceSquared = FMath::Square(5000.f);
    GetCapsuleComponent()->InitCapsuleSize(22.f, 40.f);
    bUseControllerRotationYaw = false;
    auto* Movement = GetCharacterMovement();
    Movement->bOrientRotationToMovement = false;
    Movement->SetPlaneConstraintNormal(FVector(0, 1, 0));
    Movement->bConstrainToPlane = true;
    Movement->bSnapToPlaneAtStart = true;
    Movement->MaxWalkSpeed = 350.f;
    Movement->JumpZVelocity = 660.f;
    Movement->AirControl = .8f;
    Health = CreateDefaultSubobject<ULanternHealth>(TEXT("Health"));
    Sprite = CreateDefaultSubobject<UPaperFlipbookComponent>(TEXT("PaperFlipbook"));
    Sprite->SetupAttachment(GetRootComponent());
    Sprite->SetRelativeLocation(FVector(0,0,-40));
    Sprite->SetRelativeScale3D(FVector(1.25));
    Sprite->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Sprite->SetCastShadow(false);
    Fallback = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("PreviewShape"));
    Fallback->SetupAttachment(GetRootComponent());
    Fallback->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("OrthoCamera"));
    Camera->SetupAttachment(GetRootComponent());
    Camera->SetRelativeLocation(FVector(90, 1100, 100));
    Camera->SetRelativeRotation(FRotator(0,-90,0));
    Camera->SetProjectionMode(ECameraProjectionMode::Orthographic);
    Camera->SetAutoActivate(true);
    Camera->SetOrthoWidth(1000);
    Camera->SetAutoCalculateOrthoPlanes(false);
    Camera->SetUpdateOrthoPlanes(false);
    Camera->SetOrthoNearClipPlane(1.f);
    Camera->SetOrthoFarClipPlane(2500.f);
    Camera->SetAbsolute(false,true,false);
    Camera->SetRelativeRotation(FRotator(0,-90,0));
}
void ALanternHero::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(ALanternHero, Coins);
    DOREPLIFETIME(ALanternHero, Potions);
}
void ALanternHero::OnRep_Inventory(){ OnScoreChanged.Broadcast(Coins); }
void ALanternHero::UsePotion(){ ServerUseItem(TEXT("Potion")); }
void ALanternHero::ServerUseItem_Implementation(FName Id)
{
    const float Now = GetWorld()->GetTimeSeconds();
    if (!HasAuthority() || Id != FName(TEXT("Potion")) || bDead || Potions <= 0 || Now - LastPotionTime < 1.f) return;
    if (Health->Heal(25.f)) { --Potions; LastPotionTime=Now; OnRep_Inventory(); ForceNetUpdate(); }
}
void ALanternHero::BeginPlay()
{
    Super::BeginPlay();
    Cube(Fallback, FVector(.4,.25,.75)); Tint(Fallback, FLinearColor(.05,.7,.9));
    if (!Animations.Idle) Animations.Idle = Asset<UPaperFlipbook>(TEXT("/Game/Generated/FB_Idle.FB_Idle"));
    if (!Animations.Run) Animations.Run = Asset<UPaperFlipbook>(TEXT("/Game/Generated/FB_Run.FB_Run"));
    if (!Animations.Jump) Animations.Jump = Asset<UPaperFlipbook>(TEXT("/Game/Generated/FB_Jump.FB_Jump"));
    if (!Animations.Fall) Animations.Fall = Asset<UPaperFlipbook>(TEXT("/Game/Generated/FB_Fall.FB_Fall"));
    if (!Animations.Attack) Animations.Attack = Asset<UPaperFlipbook>(TEXT("/Game/Generated/FB_Attack.FB_Attack"));
    if (!Animations.Hit) Animations.Hit = Asset<UPaperFlipbook>(TEXT("/Game/Generated/FB_Hit.FB_Hit"));
    if (!Animations.Death) Animations.Death = Asset<UPaperFlipbook>(TEXT("/Game/Generated/FB_Death.FB_Death"));
    if (!CollectSound) CollectSound = Asset<USoundBase>(TEXT("/Game/Generated/S_Collect.S_Collect"));
    if (!HitSound) HitSound = Asset<USoundBase>(TEXT("/Game/Generated/SC_Hit.SC_Hit"));
    if (!HitSound) HitSound = Asset<USoundBase>(TEXT("/Game/Generated/S_Hit.S_Hit"));
    if (!HitEffect) HitEffect = Asset<UNiagaraSystem>(TEXT("/Game/Generated/NS_Hit.NS_Hit"));
    if (!Attenuation) Attenuation = Asset<USoundAttenuation>(TEXT("/Game/Generated/SA_Hit.SA_Hit"));
    Fallback->SetRelativeLocation(FVector(0,-35,0));
    Fallback->SetVisibility(!Animations.Idle || Animations.Idle->GetRenderBounds().SphereRadius < 1.f);
    Health->OnDied.AddDynamic(this, &ALanternHero::Die);
    Sprite->OnFinishedPlaying.AddDynamic(this, &ALanternHero::FinishAnimation);
    Play(Animations.Idle, true);
    if (auto* PC = Cast<ALanternController>(GetController())) PC->SyncHUD();
}
void ALanternHero::SetupPlayerInputComponent(UInputComponent* Input)
{
    Super::SetupPlayerInputComponent(Input);
    auto* Enhanced = Cast<UEnhancedInputComponent>(Input);
    auto* PC = Cast<APlayerController>(GetController());
    if (!Enhanced || !PC || !PC->GetLocalPlayer()) return;
    Mapping = NewObject<UInputMappingContext>(this);
    MoveAction = NewObject<UInputAction>(this); MoveAction->ValueType = EInputActionValueType::Axis1D;
    JumpAction = NewObject<UInputAction>(this); JumpAction->ValueType = EInputActionValueType::Boolean;
    AttackAction = NewObject<UInputAction>(this); AttackAction->ValueType = EInputActionValueType::Boolean;
    Mapping->MapKey(MoveAction, EKeys::D);
    Mapping->MapKey(MoveAction, EKeys::Right);
    auto* DeadZone = NewObject<UInputModifierDeadZone>(Mapping);
    DeadZone->LowerThreshold = .2f;
    Mapping->MapKey(MoveAction, EKeys::Gamepad_LeftX).Modifiers.Add(DeadZone);
    for (const FKey& Key : {EKeys::A, EKeys::Left})
        Mapping->MapKey(MoveAction, Key).Modifiers.Add(NewObject<UInputModifierNegate>(Mapping));
    Mapping->MapKey(JumpAction, EKeys::SpaceBar);
    Mapping->MapKey(JumpAction, EKeys::Gamepad_FaceButton_Bottom);
    Mapping->MapKey(AttackAction, EKeys::F);
    Mapping->MapKey(AttackAction, EKeys::Gamepad_FaceButton_Left);
    Enhanced->BindAction(MoveAction, ETriggerEvent::Triggered, this, &ALanternHero::Move);
    Enhanced->BindAction(JumpAction, ETriggerEvent::Started, this, &ALanternHero::StartJump);
    Enhanced->BindAction(JumpAction, ETriggerEvent::Completed, this, &ALanternHero::FinishJump);
    Enhanced->BindAction(AttackAction, ETriggerEvent::Started, this, &ALanternHero::Attack);
    Input->BindKey(EKeys::E, IE_Pressed, this, &ALanternHero::UsePotion);
    if (auto* Subsystem = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(PC->GetLocalPlayer()))
        Subsystem->AddMappingContext(Mapping, 0);
}
void ALanternHero::Move(const FInputActionValue& Value)
{
    const float X = Value.Get<float>();
    if (bDead || FMath::IsNearlyZero(X)) return;
    Facing = FMath::Sign(X);
    Sprite->SetRelativeScale3D(FVector(1.25 * Facing, 1.25, 1.25));
    AddMovementInput(FVector::ForwardVector, X);
}
void ALanternHero::StartJump()
{
    if (bDead) return;
    if (GetCharacterMovement()->IsMovingOnGround()) { bCoyoteConsumed = true; Jump(); }
    else if (!bCoyoteConsumed && GetWorld()->GetTimeSeconds() - LastGroundedAt <= .12f)
    {
        bCoyoteConsumed = true;
        LaunchCharacter(FVector(0,0,GetCharacterMovement()->JumpZVelocity), false, true);
    }
}
void ALanternHero::FinishJump() { StopJumping(); }
void ALanternHero::Play(UPaperFlipbook* Clip, bool bLoop, float Rate)
{
    if (!Clip) Clip = Animations.Idle;
    if (!Clip) return;
    if (Sprite->GetFlipbook() != Clip)
    {
        Sprite->SetFlipbook(Clip);
        Sprite->SetLooping(bLoop);
        Sprite->PlayFromStart();
    }
    Sprite->SetPlayRate(Rate);
    Fallback->SetVisibility(Sprite->CalcBounds(FTransform::Identity).SphereRadius < 1.f);
}
void ALanternHero::FinishAnimation()
{
    AttackUntil = FMath::Min(AttackUntil, GetWorld()->GetTimeSeconds());
}
void ALanternHero::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    const float Now = GetWorld()->GetTimeSeconds();
    if (bDead) { Play(Animations.Death, false); return; }
    if (GetCharacterMovement()->IsMovingOnGround())
    {
        LastGroundedAt = Now;
        bCoyoteConsumed = false;
    }
    if (HasAuthority() && GetActorLocation().Z < -160.f) { TakeHit(1000.f); return; }
    if (!IsLocallyControlled() && FMath::Abs(GetVelocity().X)>10.f) Facing = FMath::Sign(GetVelocity().X);
    if (Now < HitUntil) Play(Animations.Hit, false);
    else if (Now < AttackUntil) Play(Animations.Attack, false);
    else if (GetCharacterMovement()->IsFalling()) Play(GetVelocity().Z > 0 ? Animations.Jump : Animations.Fall, true);
    else if (FMath::Abs(GetVelocity().X) > 10.f) Play(Animations.Run, true, FMath::Clamp(FMath::Abs(GetVelocity().X)/350.f,.3f,1.4f));
    else Play(Animations.Idle, true);
    const float Squash = Now < HitUntil ? .65f : 1.f;
    Fallback->SetRelativeScale3D(FVector(.4, .25, .75*Squash));
    if (Now < HitUntil) Sprite->SetRelativeScale3D(FVector(1.25*Facing,1.25,.95));
    else Sprite->SetRelativeScale3D(FVector(1.25*Facing,1.25,1.25));
}
void ALanternHero::Attack()
{
    if (bDead) return;
    if (HasAuthority()) { AttackAuthority(); return; }
    const float Now = GetWorld()->GetTimeSeconds();
    if (Now < AttackUntil) return;
    AttackUntil = Now + .33f;
    OnAttackVisual();
    ServerAttack(Facing);
}
void ALanternHero::ServerAttack_Implementation(float Direction)
{
    if (!HasAuthority() || !FMath::IsFinite(Direction) || FMath::Abs(Direction) != 1.f) return;
    Facing = Direction;
    AttackAuthority();
}
void ALanternHero::AttackAuthority()
{
    const float Now = GetWorld()->GetTimeSeconds();
    if (bDead || Now < AttackUntil) return;
    AttackUntil = Now + .33f;
    OnAttackVisual();
    for (TActorIterator<ALanternCrawler> It(GetWorld()); It; ++It)
    {
        const FVector Delta = It->GetActorLocation() - GetActorLocation();
        if (Delta.X*Facing >= 0.f && FMath::Abs(Delta.X) <= 120.f && FMath::Abs(Delta.Z) <= 70.f)
        {
            const FVector HitLocation = It->GetActorLocation();
            It->Strike();
            if (HitEffect) UNiagaraFunctionLibrary::SpawnSystemAtLocation(this, HitEffect, HitLocation, FRotator::ZeroRotator, FVector(1.f), true);
            if (HitSound) UGameplayStatics::PlaySoundAtLocation(this, HitSound, HitLocation, 1.f, 1.f, 0.f, Attenuation);
        }
    }
}
void ALanternHero::TakeHit(float Damage)
{
    const float Now = GetWorld()->GetTimeSeconds();
    if (!HasAuthority() || bDead || Now < DamageAllowedAt) return;
    DamageAllowedAt = Now + .8f;
    HitUntil = Now + .22f;
    Health->Damage(Damage);
    if (HitSound) UGameplayStatics::PlaySoundAtLocation(this, HitSound, GetActorLocation(), 1.f, 1.f, 0.f, Attenuation);
}
void ALanternHero::Collect()
{
    if (!HasAuthority() || bDead) return;
    ++Coins; OnRep_Inventory(); ForceNetUpdate();
    if (CollectSound) UGameplayStatics::PlaySoundAtLocation(this, CollectSound, GetActorLocation());
}
void ALanternHero::Die()
{
    bDead = true;
    GetCharacterMovement()->DisableMovement();
    Play(Animations.Death, false);
    if (HasAuthority())
        if (auto* Mode = GetWorld()->GetAuthGameMode<ALanternGameMode>()) Mode->RestartSoon();
}
ALanternCollectible::ALanternCollectible()
{
    PrimaryActorTick.bCanEverTick = false;
    bReplicates = true;
    bAlwaysRelevant = false;
    NetCullDistanceSquared = FMath::Square(5000.f);
    Trigger = CreateDefaultSubobject<USphereComponent>(TEXT("Trigger"));
    SetRootComponent(Trigger);
    Trigger->InitSphereRadius(25.f);
    Trigger->SetCollisionProfileName(TEXT("OverlapAllDynamic"));
    Sprite = CreateDefaultSubobject<UPaperSpriteComponent>(TEXT("CoinSprite"));
    Sprite->SetupAttachment(Trigger); Sprite->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Fallback = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("PreviewCoin"));
    Fallback->SetupAttachment(Trigger); Fallback->SetCollisionEnabled(ECollisionEnabled::NoCollision);
}
void ALanternCollectible::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(ALanternCollectible, bCollected);
}
void ALanternCollectible::OnRep_Collected()
{
    SetActorHiddenInGame(bCollected);
    SetActorEnableCollision(!bCollected);
}
void ALanternCollectible::BeginPlay()
{
    Super::BeginPlay();
    if (!SpriteAsset) SpriteAsset = Asset<UPaperSprite>(TEXT("/Game/Generated/SPR_Coin.SPR_Coin"));
    Sprite->SetSprite(SpriteAsset);
    Sprite->SetRelativeLocation(FVector(0,0,-16));
    Cube(Fallback, FVector(.3,.15,.3)); Tint(Fallback, FLinearColor(1.f,.65f,.04f));
    Fallback->SetRelativeLocation(FVector(0,-35,0));
    Fallback->SetVisibility(!SpriteAsset || Sprite->CalcBounds(FTransform::Identity).SphereRadius < 1.f);
}
void ALanternCollectible::NotifyActorBeginOverlap(AActor* Other)
{
    Super::NotifyActorBeginOverlap(Other);
    if (!HasAuthority()) return;
    if (auto* Hero = Cast<ALanternHero>(Other); Hero && !bCollected)
    {
        bCollected = true; Hero->Collect();
        if (!bReusable) { Destroy(); return; }
        OnRep_Collected(); ForceNetUpdate();
        GetWorldTimerManager().SetTimer(RespawnTimer,this,&ALanternCollectible::Reappear,15.f,false);
    }
}
void ALanternCollectible::Reappear()
{
    bCollected = false;
    OnRep_Collected(); ForceNetUpdate();
}
ALanternCrawler::ALanternCrawler()
{
    PrimaryActorTick.bCanEverTick = true;
    bReplicates = true;
    SetReplicateMovement(true);
    NetCullDistanceSquared = FMath::Square(5000.f);
    Trigger = CreateDefaultSubobject<USphereComponent>(TEXT("Body"));
    SetRootComponent(Trigger); Trigger->InitSphereRadius(30.f);
    Trigger->SetCollisionProfileName(TEXT("OverlapAllDynamic"));
    Sprite = CreateDefaultSubobject<UPaperSpriteComponent>(TEXT("CrawlerSprite"));
    Sprite->SetupAttachment(Trigger); Sprite->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Fallback = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("PreviewCrawler"));
    Fallback->SetupAttachment(Trigger); Fallback->SetCollisionEnabled(ECollisionEnabled::NoCollision);
}
void ALanternCrawler::BeginPlay()
{
    Super::BeginPlay();
    Origin = GetActorLocation();
    if (!SpriteAsset) SpriteAsset = Asset<UPaperSprite>(TEXT("/Game/Generated/SPR_Crawler.SPR_Crawler"));
    Sprite->SetSprite(SpriteAsset); Sprite->SetRelativeLocation(FVector(0,0,-30));
    Cube(Fallback, FVector(.55,.28,.5)); Tint(Fallback, FLinearColor(.85,.08,.28));
    Fallback->SetRelativeLocation(FVector(0,-35,0));
    Fallback->SetVisibility(!SpriteAsset || Sprite->CalcBounds(FTransform::Identity).SphereRadius < 1.f);
}
void ALanternCrawler::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (!HasAuthority()) return;
    Age += DeltaSeconds;
    SetActorLocation(Origin + FVector(FMath::Sin(Age * PatrolSpeed / PatrolDistance)*PatrolDistance,0,0));
    for (TActorIterator<ALanternHero> It(GetWorld()); It; ++It)
        if (FVector::DistSquared(It->GetActorLocation(), GetActorLocation()) < FMath::Square(60.f)) It->TakeHit(20.f);
}
void ALanternCrawler::Strike()
{
    if (!HasAuthority()) return;
    if (--HitPoints <= 0) Destroy();
    else { Sprite->SetSpriteColor(FLinearColor(1.f,.25f,.25f)); Tint(Fallback,FLinearColor(1.f,.5f,.5f)); }
}
TSharedRef<SWidget> ULanternHUD::RebuildWidget()
{
    if (!WidgetTree) WidgetTree = NewObject<UWidgetTree>(this, TEXT("NativeTree"));
    if (!WidgetTree->RootWidget)
    {
        auto* Canvas = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("HUDRoot"));
        WidgetTree->RootWidget = Canvas;
        auto* Info = WidgetTree->ConstructWidget<UVerticalBox>();
        auto* InfoSlot = Canvas->AddChildToCanvas(Info);
        // Relative safe-area anchors keep the HUD inside the actual PIE viewport at all DPIs.
        InfoSlot->SetAnchors(FAnchors(.05f,.04f,.58f,.04f));
        InfoSlot->SetAlignment(FVector2D(0,0));
        InfoSlot->SetOffsets(FMargin(12,12,12,160));
        auto* Title = WidgetTree->ConstructWidget<UTextBlock>();
        Title->SetText(FText::FromString(TEXT("LANTERN RUN   |   HP")));
        Title->SetAutoWrapText(true);
        Info->AddChildToVerticalBox(Title);
        HealthBar = WidgetTree->ConstructWidget<UProgressBar>(UProgressBar::StaticClass(), TEXT("HealthBar"));
        HealthBar->SetPercent(1.f); Info->AddChildToVerticalBox(HealthBar);
        ScoreText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("ScoreText"));
        Info->AddChildToVerticalBox(ScoreText);
        StatusText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("StatusText"));
        StatusText->SetText(FText::FromString(TEXT("A/D move   SPACE jump   F strike   E heal")));
        StatusText->SetAutoWrapText(true);
        Info->AddChildToVerticalBox(StatusText);
        PauseButton = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass(), TEXT("PauseButton"));
        PauseLabel = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("PauseLabel"));
        PauseLabel->SetText(FText::FromString(TEXT("PAUSE"))); PauseButton->AddChild(PauseLabel);
        auto* PauseSlot = Canvas->AddChildToCanvas(PauseButton);
        PauseSlot->SetAnchors(FAnchors(.95f,.04f)); PauseSlot->SetAlignment(FVector2D(1,0));
        PauseSlot->SetPosition(FVector2D(-12,12)); PauseSlot->SetSize(FVector2D(140,46));
    }
    return Super::RebuildWidget();
}
void ULanternHUD::NativeConstruct()
{
    Super::NativeConstruct();
    if (PauseButton) PauseButton->OnClicked.AddUniqueDynamic(this, &ULanternHUD::OnPause);
}
void ULanternHUD::NativeDestruct()
{
    if (PauseButton) PauseButton->OnClicked.RemoveDynamic(this, &ULanternHUD::OnPause);
    UnbindHero();
    Super::NativeDestruct();
}
void ULanternHUD::UnbindHero()
{
    if (!IsValid(BoundHero)) return;
    BoundHero->Health->OnHealthChanged.RemoveDynamic(this,&ULanternHUD::UpdateHealth);
    BoundHero->Health->OnDied.RemoveDynamic(this,&ULanternHUD::OnDeath);
    BoundHero->OnScoreChanged.RemoveDynamic(this,&ULanternHUD::UpdateScore);
    BoundHero = nullptr;
}
void ULanternHUD::BindHero(ALanternHero* Hero)
{
    if (!Hero || Hero == BoundHero) return;
    UnbindHero(); BoundHero = Hero;
    Hero->Health->OnHealthChanged.AddUniqueDynamic(this,&ULanternHUD::UpdateHealth);
    Hero->Health->OnDied.AddUniqueDynamic(this,&ULanternHUD::OnDeath);
    Hero->OnScoreChanged.AddUniqueDynamic(this,&ULanternHUD::UpdateScore);
    UpdateHealth(Hero->Health->Current, Hero->Health->MaxHealth); UpdateScore(Hero->Coins);
}
void ULanternHUD::UpdateHealth(float Current,float Max)
{
    if (!HealthBar) return;
    const float Fraction = Max > 0 ? Current/Max : 0;
    HealthBar->SetPercent(Fraction);
    HealthBar->SetFillColorAndOpacity(Fraction > .5f ? FLinearColor(.2,.8,.5) : FLinearColor(.9,.2,.1));
}
void ULanternHUD::UpdateScore(int32 Score)
{
    if (ScoreText && BoundHero)
    {
        ScoreText->SetText(FText::FromString(FString::Printf(TEXT("Lanterns: %d / %d   Potions: %d"), Score, BoundHero->Goal, BoundHero->Potions)));
        if (Score >= BoundHero->Goal) ShowStatus(FText::FromString(TEXT("ALL LANTERNS FOUND!")));
    }
}
void ULanternHUD::ShowStatus(const FText& Status) { if (StatusText) StatusText->SetText(Status); }
void ULanternHUD::SetPauseLabel(bool bPaused)
{
    if (PauseLabel) PauseLabel->SetText(FText::FromString(bPaused ? TEXT("RESUME") : TEXT("PAUSE")));
}
void ULanternHUD::OnDeath() { ShowStatus(FText::FromString(TEXT("TRY AGAIN..."))); }
void ULanternHUD::OnPause()
{
    if (auto* PC = Cast<ALanternController>(GetOwningPlayer())) PC->TogglePause();
}
ALanternController::ALanternController()
{
    HUDClass = ULanternHUD::StaticClass();
    bShowMouseCursor = true;
}
void ALanternController::BeginPlay()
{
    Super::BeginPlay();
    if (IsLocalController())
    {
        if (UClass* BlueprintHUD = LoadClass<ULanternHUD>(nullptr,TEXT("/Game/Generated/WBP_HUD.WBP_HUD_C"),nullptr,LOAD_NoWarn))
            HUDClass = BlueprintHUD;
        HUD = CreateWidget<ULanternHUD>(this, HUDClass);
        if (HUD) HUD->AddToViewport();
        SyncHUD();
        SetInputMode(FInputModeGameOnly());
    }
}
void ALanternController::SetupInputComponent()
{
    Super::SetupInputComponent();
    InputComponent->BindKey(EKeys::Escape, IE_Pressed, this, &ALanternController::TogglePause).bExecuteWhenPaused = true;
}
void ALanternController::OnPossess(APawn* Pawn)
{
    Super::OnPossess(Pawn);
    SyncHUD();
}
void ALanternController::OnRep_Pawn()
{
    Super::OnRep_Pawn();
    SyncHUD();
}
void ALanternController::SyncHUD()
{
    ALanternHero* Hero = Cast<ALanternHero>(GetPawn());
    if (IsLocalController() && Hero && GetViewTarget() != Hero) SetViewTarget(Hero);
    if (HUD) HUD->BindHero(Hero);
}
void ALanternController::TogglePause()
{
    const bool bPaused = !UGameplayStatics::IsGamePaused(this);
    if (!UGameplayStatics::SetGamePaused(this,bPaused)) return;
    if (bPaused) { FInputModeGameAndUI Mode; Mode.SetHideCursorDuringCapture(false); SetInputMode(Mode); }
    else SetInputMode(FInputModeGameOnly());
    bShowMouseCursor = true;
    if (HUD) HUD->SetPauseLabel(bPaused);
}
void ALanternGameState::BeginPlay()
{
    Super::BeginPlay();
    if (!HasAuthority()) BuildArena(GetWorld());
}
ALanternGameMode::ALanternGameMode()
{
    DefaultPawnClass = ALanternHero::StaticClass();
    PlayerControllerClass = ALanternController::StaticClass();
    GameStateClass = ALanternGameState::StaticClass();
}
AActor* ALanternGameMode::ChoosePlayerStart_Implementation(AController* Player)
{
    FActorSpawnParameters Params;
    Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
    return GetWorld()->SpawnActor<APlayerStart>(FVector(-300 - 100.f*(NextSpawn++ % 2),0,55),FRotator::ZeroRotator,Params);
}
void ALanternGameMode::StartPlay()
{
    UWorld* W = GetWorld();
    BuildArena(W);
    for (const FVector& P : {FVector(10,0,45), FVector(180,0,170), FVector(590,0,270), FVector(1020,0,180), FVector(1500,0,290), FVector(1710,0,45)})
        if (auto* Coin = W->SpawnActor<ALanternCollectible>(P, FRotator::ZeroRotator)) Coin->bReusable = true;
    for (float X : {420.f, 760.f, 930.f, 1220.f, 1430.f})
        W->SpawnActor<ALanternCrawler>(FVector(X,0,33), FRotator::ZeroRotator);
    Super::StartPlay();
}
void ALanternGameMode::RestartSoon()
{
    GetWorldTimerManager().SetTimer(RestartTimer,this,&ALanternGameMode::RestartMap,1.5f,false);
}
void ALanternGameMode::RestartMap()
{
    if (GetNetMode() == NM_Standalone) { UGameplayStatics::OpenLevel(this, FName(*UGameplayStatics::GetCurrentLevelName(this,true))); return; }
    for (FConstPlayerControllerIterator It = GetWorld()->GetPlayerControllerIterator(); It; ++It)
    {
        APlayerController* PC = It->Get();
        ALanternHero* Hero = PC ? Cast<ALanternHero>(PC->GetPawn()) : nullptr;
        if (Hero && Hero->Health->Current <= 0.f) { PC->UnPossess(); Hero->Destroy(); RestartPlayer(PC); }
    }
}
