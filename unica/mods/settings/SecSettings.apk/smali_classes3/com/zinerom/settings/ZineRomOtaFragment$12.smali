.class Lcom/zinerom/settings/ZineRomOtaFragment$12;
.super Ljava/lang/Object;
.source "ZineRomOtaFragment.java"
# interfaces
.implements Ljava/lang/Runnable;
# annotations
.annotation system Ldalvik/annotation/EnclosingMethod;
    value = Lcom/zinerom/settings/ZineRomOtaFragment;->doInstall(Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;)V
.end annotation
.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x0
    name = null
.end annotation
# instance fields
.field final synthetic this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
.field final synthetic val$act:Landroidx/fragment/app/FragmentActivity;
.field final synthetic val$t:Ljava/lang/Throwable;
# direct methods
.method constructor <init>(Lcom/zinerom/settings/ZineRomOtaFragment;Landroidx/fragment/app/FragmentActivity;Ljava/lang/Throwable;)V
    .registers 4
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "()V"
        }
    .end annotation
    iput-object p1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iput-object p2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->val$act:Landroidx/fragment/app/FragmentActivity;
    iput-object p3, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->val$t:Ljava/lang/Throwable;
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method
# virtual methods
.method public run()V
    .registers 6
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    const/4 v1, 0x0
    invoke-static {v0, v1}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$102(Lcom/zinerom/settings/ZineRomOtaFragment;Z)Z
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iget-object v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->val$act:Landroidx/fragment/app/FragmentActivity;
    const-string v2, "zinerom_ota_install_title"
    invoke-static {v1, v2}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$200(Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;)Ljava/lang/String;
    move-result-object v1
    const-string v2, "zinerom_ota_install"
    invoke-static {v0, v2, v1}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$300(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;Ljava/lang/String;)V
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    new-instance v1, Ljava/lang/StringBuilder;
    invoke-direct {v1}, Ljava/lang/StringBuilder;-><init>()V
    iget-object v3, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->val$act:Landroidx/fragment/app/FragmentActivity;
    const-string v4, "zinerom_ota_status_error"
    invoke-static {v3, v4}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$200(Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;)Ljava/lang/String;
    move-result-object v3
    invoke-virtual {v1, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    move-result-object v1
    const-string v3, " "
    invoke-virtual {v1, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    move-result-object v1
    iget-object v3, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->val$t:Ljava/lang/Throwable;
    invoke-virtual {v3}, Ljava/lang/Throwable;->toString()Ljava/lang/String;
    move-result-object v3
    invoke-virtual {v1, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    move-result-object v1
    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;
    move-result-object v1
    const-string v3, "zinerom_ota_status"
    invoke-static {v0, v3, v1}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$300(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;Ljava/lang/String;)V
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    const-string v1, "zinerom_ota_check"
    const/4 v3, 0x1
    invoke-static {v0, v1, v3}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$600(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;Z)V
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    const-string v1, "zinerom_ota_download"
    invoke-static {v0, v1, v3}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$600(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;Z)V
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$12;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    invoke-static {v0, v2, v3}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$600(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;Z)V
    return-void
.end method
