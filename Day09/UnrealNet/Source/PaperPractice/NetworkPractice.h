#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "GameFramework/GameModeBase.h"
#include "NetworkPractice.generated.h"
class UTextRenderComponent;
class UStaticMeshComponent;
UCLASS()
class PAPERPRACTICE_API ANetworkHero : public ACharacter
{
    GENERATED_BODY()
public:
    ANetworkHero();
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
    UPROPERTY(ReplicatedUsing=OnRep_Health, BlueprintReadOnly) int32 Health = 100;
    UPROPERTY(ReplicatedUsing=OnRep_Health, BlueprintReadOnly) int32 Potions = 2;
    UFUNCTION(Server, Reliable) void ServerUseItem(FName Id);
    UFUNCTION(Server, Reliable) void ServerRequestPracticeDamage();
    UFUNCTION() void OnRep_Health();
protected:
    virtual void BeginPlay() override;
    virtual void SetupPlayerInputComponent(UInputComponent* Input) override;
private:
    UPROPERTY(VisibleAnywhere) TObjectPtr<UTextRenderComponent> HealthText;
    UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Body;
    float LastAction = -100.f;
    void UsePotion();
    void RequestDamage();
    void MoveRight(float V);
    void MoveForward(float V);
    bool CanAct();
};
UCLASS()
class PAPERPRACTICE_API ANetworkPracticeMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    ANetworkPracticeMode();
    virtual void StartPlay() override;
protected:
    virtual AActor* ChoosePlayerStart_Implementation(AController* Player) override;
};
