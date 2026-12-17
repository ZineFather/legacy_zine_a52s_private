.class Lcom/zinerom/settings/ZineRomOtaFragment$2;
.super Ljava/lang/Object;
.source "ZineRomOtaFragment.java"
# interfaces
.implements Ljava/lang/Runnable;
# annotations
.annotation system Ldalvik/annotation/EnclosingMethod;
    value = Lcom/zinerom/settings/ZineRomOtaFragment;->doCheck(Landroidx/fragment/app/FragmentActivity;)V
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
    iput-object p1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$2;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iput-object p2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$2;->val$act:Landroidx/fragment/app/FragmentActivity;
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method
# virtual methods
.method public run()V
    .registers 4
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$2;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    const/4 v1, 0x0
    invoke-static {v0, v1}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$102(Lcom/zinerom/settings/ZineRomOtaFragment;Z)Z
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$2;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iget-object v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$2;->val$act:Landroidx/fragment/app/FragmentActivity;
    const-string v2, "zinerom_ota_check_action"
    invoke-static {v1, v2}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$200(Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;)Ljava/lang/String;
    move-result-object v1
    const-string v2, "zinerom_ota_check"
    invoke-static {v0, v2, v1}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$300(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;Ljava/lang/String;)V
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$2;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    invoke-static {v0}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$400(Lcom/zinerom/settings/ZineRomOtaFragment;)V
    return-void
.end method
