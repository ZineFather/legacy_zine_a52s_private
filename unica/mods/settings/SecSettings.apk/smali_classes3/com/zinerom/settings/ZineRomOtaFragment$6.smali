.class Lcom/zinerom/settings/ZineRomOtaFragment$6;
.super Ljava/lang/Object;
.source "ZineRomOtaFragment.java"
# interfaces
.implements Ljava/lang/Runnable;
# annotations
.annotation system Ldalvik/annotation/EnclosingMethod;
    value = Lcom/zinerom/settings/ZineRomOtaFragment;->finishDownloadError(Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;)V
.end annotation
.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x0
    name = null
.end annotation
# instance fields
.field final synthetic this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
.field final synthetic val$msg:Ljava/lang/String;
# direct methods
.method constructor <init>(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;)V
    .registers 3
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "()V"
        }
    .end annotation
    iput-object p1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$6;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iput-object p2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$6;->val$msg:Ljava/lang/String;
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method
# virtual methods
.method public run()V
    .registers 4
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$6;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    const/4 v1, 0x0
    invoke-static {v0, v1}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$102(Lcom/zinerom/settings/ZineRomOtaFragment;Z)Z
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$6;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    invoke-static {v0}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$400(Lcom/zinerom/settings/ZineRomOtaFragment;)V
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$6;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    const-string v1, "zinerom_ota_status"
    iget-object v2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$6;->val$msg:Ljava/lang/String;
    invoke-static {v0, v1, v2}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$300(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;Ljava/lang/String;)V
    return-void
.end method
