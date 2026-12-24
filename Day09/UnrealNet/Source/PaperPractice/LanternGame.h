#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "GameFramework/Actor.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/GameStateBase.h"
#include "GameFramework/PlayerController.h"
#include "Components/ActorComponent.h"
#include "Blueprint/UserWidget.h"
#include "LanternGame.generated.h"

class UCameraComponent;
class UPaperFlipbook;
class UPaperFlipbookComponent;
class UPaperSprite;
class UPaperSpriteComponent;
class UStaticMeshComponent;
class USphereComponent;
class UInputAction;
class UInputMappingContext;
class UProgressBar;
class UTextBlock;
class UButton;
class UNiagaraSystem;
class USoundBase;
class USoundAttenuation;
struct FInputActionValue;
class ALanternHero;

DECLARE_DYNAMIC_MULTICAST_DELEGATE_TwoParams(FLanternHealthEvent, float, Current, float, Max);
DECLARE_DYNAMIC_MULTICAST_DELEGATE(FLanternDeathEvent);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FLanternScoreEvent, int32, Score);

UCLASS(ClassGroup=(Lantern), meta=(BlueprintSpawnableComponent))
class PAPERPRACTICE_API ULanternHealth : public UActorComponent
{
    GENERATED_BODY()
public:
    ULanternHealth();
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
    UPROPERTY(Replicated, EditAnywhere, BlueprintReadOnly, Category="Health") float MaxHealth = 100.f;
    UPROPERTY(ReplicatedUsing=OnRep_Current, VisibleAnywhere, BlueprintReadOnly, Category="Health") float Current = 100.f;
    UPROPERTY(BlueprintAssignable) FLanternHealthEvent OnHealthChanged;
    UPROPERTY(BlueprintAssignable) FLanternDeathEvent OnDied;
    UFUNCTION(BlueprintCallable) void Damage(float Amount);
    bool Heal(float Amount);
    UFUNCTION() void OnRep_Current();
protected:
    virtual void BeginPlay() override;
};

USTRUCT(BlueprintType)
struct FLanternAnimations
{
    GENERATED_BODY()
    UPROPERTY(EditAnywhere, BlueprintReadWrite) TObjectPtr<UPaperFlipbook> Idle;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) TObjectPtr<UPaperFlipbook> Run;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) TObjectPtr<UPaperFlipbook> Jump;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) TObjectPtr<UPaperFlipbook> Fall;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) TObjectPtr<UPaperFlipbook> Attack;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) TObjectPtr<UPaperFlipbook> Hit;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) TObjectPtr<UPaperFlipbook> Death;
};

UCLASS()
class PAPERPRACTICE_API ALanternHero : public ACharacter
{
    GENERATED_BODY()
public:
    ALanternHero();
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
    virtual void Tick(float DeltaSeconds) override;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly) TObjectPtr<ULanternHealth> Health;
    UPROPERTY(BlueprintAssignable) FLanternScoreEvent OnScoreChanged;
    UPROPERTY(ReplicatedUsing=OnRep_Inventory, VisibleAnywhere, BlueprintReadOnly) int32 Coins = 0;
    UPROPERTY(ReplicatedUsing=OnRep_Inventory, VisibleAnywhere, BlueprintReadOnly) int32 Potions = 2;
    UFUNCTION() void OnRep_Inventory();
    UFUNCTION(Server, Reliable) void ServerUseItem(FName Id);
    UFUNCTION(Server, Reliable) void ServerAttack(float Direction);
    UPROPERTY(EditAnywhere, BlueprintReadWrite) int32 Goal = 6;
    UFUNCTION(BlueprintCallable) void Collect();
    UFUNCTION(BlueprintCallable) void TakeHit(float Damage);
    UFUNCTION(BlueprintImplementableEvent) void OnAttackVisual();

protected:
    virtual void BeginPlay() override;
    virtual void SetupPlayerInputComponent(UInputComponent* Input) override;
    UPROPERTY(VisibleAnywhere) TObjectPtr<UCameraComponent> Camera;
    UPROPERTY(VisibleAnywhere) TObjectPtr<UPaperFlipbookComponent> Sprite;
    UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Fallback;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Animation") FLanternAnimations Animations;
    UPROPERTY(EditAnywhere, Category="Effects") TObjectPtr<UNiagaraSystem> HitEffect;
    UPROPERTY(EditAnywhere, Category="Effects") TObjectPtr<USoundBase> HitSound;
    UPROPERTY(EditAnywhere, Category="Effects") TObjectPtr<USoundBase> CollectSound;
    UPROPERTY(EditAnywhere, Category="Effects") TObjectPtr<USoundAttenuation> Attenuation;

private:
    UPROPERTY() TObjectPtr<UInputAction> MoveAction;
    UPROPERTY() TObjectPtr<UInputAction> JumpAction;
    UPROPERTY() TObjectPtr<UInputAction> AttackAction;
    UPROPERTY() TObjectPtr<UInputMappingContext> Mapping;
    void Move(const FInputActionValue& Value);
    void Attack();
    void UsePotion();
    void AttackAuthority();
    float LastPotionTime = -100.f;
    void StartJump();
    void FinishJump();
    UFUNCTION() void Die();
    UFUNCTION() void FinishAnimation();
    void Play(UPaperFlipbook* Clip, bool bLoop, float Rate = 1.f);
    float Facing = 1.f;
    float AttackUntil = 0.f;
    float HitUntil = 0.f;
    float DamageAllowedAt = 0.f;
    float LastGroundedAt = -100.f;
    bool bCoyoteConsumed = false;
    bool bDead = false;
};

UCLASS()
class PAPERPRACTICE_API ALanternCollectible : public AActor
{
    GENERATED_BODY()
public:
    ALanternCollectible();
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
    UPROPERTY(EditAnywhere) bool bReusable = false;
protected:
    virtual void BeginPlay() override;
    virtual void NotifyActorBeginOverlap(AActor* Other) override;
    UPROPERTY(VisibleAnywhere) TObjectPtr<USphereComponent> Trigger;
    UPROPERTY(VisibleAnywhere) TObjectPtr<UPaperSpriteComponent> Sprite;
    UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Fallback;
    UPROPERTY(EditAnywhere) TObjectPtr<UPaperSprite> SpriteAsset;
private:
    UPROPERTY(ReplicatedUsing=OnRep_Collected) bool bCollected = false;
    UFUNCTION() void OnRep_Collected();
    void Reappear();
    FTimerHandle RespawnTimer;
};

UCLASS()
class PAPERPRACTICE_API ALanternCrawler : public AActor
{
    GENERATED_BODY()
public:
    ALanternCrawler();
    virtual void Tick(float DeltaSeconds) override;
    UFUNCTION(BlueprintCallable) void Strike();
protected:
    virtual void BeginPlay() override;
    UPROPERTY(VisibleAnywhere) TObjectPtr<USphereComponent> Trigger;
    UPROPERTY(VisibleAnywhere) TObjectPtr<UPaperSpriteComponent> Sprite;
    UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Fallback;
    UPROPERTY(EditAnywhere) TObjectPtr<UPaperSprite> SpriteAsset;
    UPROPERTY(EditAnywhere) float PatrolDistance = 130.f;
    UPROPERTY(EditAnywhere) float PatrolSpeed = 85.f;
private:
    FVector Origin;
    float Age = 0.f;
    int32 HitPoints = 2;
};

UCLASS()
class PAPERPRACTICE_API ULanternHUD : public UUserWidget
{
    GENERATED_BODY()
public:
    void BindHero(ALanternHero* Hero);
    void ShowStatus(const FText& Status);
    void SetPauseLabel(bool bPaused);
protected:
    virtual TSharedRef<SWidget> RebuildWidget() override;
    virtual void NativeConstruct() override;
    virtual void NativeDestruct() override;
    UPROPERTY(meta=(BindWidgetOptional)) TObjectPtr<UProgressBar> HealthBar;
    UPROPERTY(meta=(BindWidgetOptional)) TObjectPtr<UTextBlock> ScoreText;
    UPROPERTY(meta=(BindWidgetOptional)) TObjectPtr<UTextBlock> StatusText;
    UPROPERTY(meta=(BindWidgetOptional)) TObjectPtr<UButton> PauseButton;
    UPROPERTY(meta=(BindWidgetOptional)) TObjectPtr<UTextBlock> PauseLabel;
private:
    UPROPERTY() TObjectPtr<ALanternHero> BoundHero;
    void UnbindHero();
    UFUNCTION() void UpdateHealth(float Current, float Max);
    UFUNCTION() void UpdateScore(int32 Score);
    UFUNCTION() void OnDeath();
    UFUNCTION() void OnPause();
};

UCLASS()
class PAPERPRACTICE_API ALanternController : public APlayerController
{
    GENERATED_BODY()
public:
    ALanternController();
    UFUNCTION(BlueprintCallable) void TogglePause();
    void SyncHUD();
protected:
    virtual void BeginPlay() override;
    virtual void OnPossess(APawn* Pawn) override;
    virtual void OnRep_Pawn() override;
    virtual void SetupInputComponent() override;
    UPROPERTY(EditDefaultsOnly) TSubclassOf<ULanternHUD> HUDClass;
    UPROPERTY() TObjectPtr<ULanternHUD> HUD;
};

UCLASS()
class PAPERPRACTICE_API ALanternGameState : public AGameStateBase
{
    GENERATED_BODY()
protected:
    virtual void BeginPlay() override;
};

UCLASS()
class PAPERPRACTICE_API ALanternGameMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    ALanternGameMode();
    virtual void StartPlay() override;
    virtual AActor* ChoosePlayerStart_Implementation(AController* Player) override;
    void RestartSoon();
private:
    void RestartMap();
    FTimerHandle RestartTimer;
    int32 NextSpawn = 0;
};
