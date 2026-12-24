#include "NetworkPractice.h"
#include "Net/UnrealNetwork.h"
#include "Components/TextRenderComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/InputComponent.h"
#include "Camera/CameraComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerStart.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/World.h"
#include "UObject/ConstructorHelpers.h"
ANetworkHero::ANetworkHero()
{
    bReplicates = true;
    SetReplicateMovement(true);
    bAlwaysRelevant = false;
    NetCullDistanceSquared = FMath::Square(5000.f);
    Body = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Body"));
    Body->SetupAttachment(GetRootComponent());
    Body->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    static ConstructorHelpers::FObjectFinder<UStaticMesh> Cube(TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (Cube.Succeeded()) Body->SetStaticMesh(Cube.Object);
    Body->SetRelativeScale3D(FVector(.65f,.65f,1.2f));
    HealthText = CreateDefaultSubobject<UTextRenderComponent>(TEXT("HealthText"));
    HealthText->SetupAttachment(GetRootComponent());
    HealthText->SetRelativeLocation(FVector(0,0,110));
    HealthText->SetHorizontalAlignment(EHTA_Center);
    HealthText->SetWorldSize(27.f);
    auto* Arm = CreateDefaultSubobject<USpringArmComponent>(TEXT("Arm"));
    Arm->SetupAttachment(GetRootComponent());
    Arm->TargetArmLength = 780.f;
    Arm->SetRelativeRotation(FRotator(-50.f,0.f,0.f));
    Arm->bUsePawnControlRotation = false;
    auto* Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
    Camera->SetupAttachment(Arm);
    bUseControllerRotationYaw = false;
}
void ANetworkHero::BeginPlay(){Super::BeginPlay(); OnRep_Health();}
void ANetworkHero::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(ANetworkHero, Health);
    DOREPLIFETIME(ANetworkHero, Potions);
}
bool ANetworkHero::CanAct()
{
    if (!HasAuthority() || !GetController() || Health <= 0) return false;
    const float Now = GetWorld()->GetTimeSeconds();
    if (Now - LastAction < .5f) return false;
    LastAction = Now;
    return true;
}
void ANetworkHero::ServerUseItem_Implementation(FName Id)
{
    if (Id != TEXT("Potion") || !CanAct() || Potions <= 0 || Health >= 100) return;
    --Potions;
    Health = FMath::Min(100, Health + 25);
    OnRep_Health(); ForceNetUpdate();
}
void ANetworkHero::ServerRequestPracticeDamage_Implementation()
{
    // Training-only fixed self-damage: no client-supplied amount or target.
    if (!CanAct()) return;
    Health = FMath::Max(1, Health - 25);
    OnRep_Health(); ForceNetUpdate();
}
void ANetworkHero::OnRep_Health()
{
    HealthText->SetText(FText::FromString(FString::Printf(TEXT("HP %d | Potions %d"), Health, Potions)));
    HealthText->SetTextRenderColor(Health > 50 ? FColor::Green : FColor::Red);
}
void ANetworkHero::UsePotion(){ServerUseItem(TEXT("Potion"));}
void ANetworkHero::RequestDamage(){ServerRequestPracticeDamage();}
void ANetworkHero::MoveRight(float V){AddMovementInput(FVector::RightVector,V);}
void ANetworkHero::MoveForward(float V){AddMovementInput(FVector::ForwardVector,V);}
void ANetworkHero::SetupPlayerInputComponent(UInputComponent* Input)
{
    Super::SetupPlayerInputComponent(Input);
    Input->BindAxis(TEXT("MoveForward"),this,&ANetworkHero::MoveForward);
    Input->BindAxis(TEXT("MoveRight"),this,&ANetworkHero::MoveRight);
    Input->BindAction(TEXT("Damage"),IE_Pressed,this,&ANetworkHero::RequestDamage);
    Input->BindAction(TEXT("Potion"),IE_Pressed,this,&ANetworkHero::UsePotion);
}
ANetworkPracticeMode::ANetworkPracticeMode(){ DefaultPawnClass = ANetworkHero::StaticClass(); }
AActor* ANetworkPracticeMode::ChoosePlayerStart_Implementation(AController* Player)
{
    static int32 Index = 0;
    return GetWorld()->SpawnActor<APlayerStart>(FVector(0, 160.f * (Index++ % 8) - 480.f, 150.f), FRotator::ZeroRotator);
}
void ANetworkPracticeMode::StartPlay()
{
    if (HasAuthority())
    {
        auto* Floor = GetWorld()->SpawnActor<AStaticMeshActor>(FVector(0,0,-50), FRotator::ZeroRotator);
        if (Floor)
        {
            Floor->SetReplicates(true); Floor->bAlwaysRelevant = true;
            Floor->GetStaticMeshComponent()->SetMobility(EComponentMobility::Movable);
            Floor->GetStaticMeshComponent()->SetStaticMesh(LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube")));
            Floor->SetActorScale3D(FVector(25,25,1));
        }
    }
    Super::StartPlay();
}
