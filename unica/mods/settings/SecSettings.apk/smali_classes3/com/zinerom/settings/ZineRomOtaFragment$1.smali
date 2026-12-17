.class Lcom/zinerom/settings/ZineRomOtaFragment$1;
.super Ljava/lang/Object;
.source "ZineRomOtaFragment.java"
# interfaces
.implements Ljava/lang/Runnable;
# annotations
.annotation system Ldalvik/annotation/EnclosingMethod;
    value = Lcom/zinerom/settings/ZineRomOtaFragment;->startCheck()V
.end annotation
.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x0
    name = null
.end annotation
# instance fields
.field final synthetic this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
.field final synthetic val$act:Landroidx/fragment/app/FragmentActivity;
# direct methods
.method constructor <init>(Lcom/zinerom/settings/ZineRomOtaFragment;Landroidx/fragment/app/FragmentActivity;)V
    .registers 3
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "()V"
        }
    .end annotation
    iput-object p1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$1;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iput-object p2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$1;->val$act:Landroidx/fragment/app/FragmentActivity;
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method
# virtual methods
.method public run()V
    .registers 3
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$1;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iget-object v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$1;->val$act:Landroidx/fragment/app/FragmentActivity;
    invoke-static {v0, v1}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$000(Lcom/zinerom/settings/ZineRomOtaFragment;Landroidx/fragment/app/FragmentActivity;)V
    return-void
.end method
