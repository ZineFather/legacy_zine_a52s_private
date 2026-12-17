.class Lcom/zinerom/settings/ZineRomOtaFragment$7;
.super Ljava/lang/Object;
.source "ZineRomOtaFragment.java"
# interfaces
.implements Ljava/lang/Runnable;
# annotations
.annotation system Ldalvik/annotation/EnclosingMethod;
    value = Lcom/zinerom/settings/ZineRomOtaFragment;->postProgress(Landroidx/fragment/app/FragmentActivity;JJI)V
.end annotation
.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x0
    name = null
.end annotation
# instance fields
.field final synthetic this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
.field final synthetic val$done:J
.field final synthetic val$pct:I
.field final synthetic val$prefix:Ljava/lang/String;
.field final synthetic val$total:J
# direct methods
.method constructor <init>(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;IJJ)V
    .registers 8
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "()V"
        }
    .end annotation
    iput-object p1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iput-object p2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->val$prefix:Ljava/lang/String;
    iput p3, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->val$pct:I
    iput-wide p4, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->val$done:J
    iput-wide p6, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->val$total:J
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method
# virtual methods
.method public run()V
    .registers 6
    new-instance v0, Ljava/lang/StringBuilder;
    invoke-direct {v0}, Ljava/lang/StringBuilder;-><init>()V
    iget-object v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->val$prefix:Ljava/lang/String;
    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    move-result-object v0
    const-string v1, " "
    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    move-result-object v0
    iget v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->val$pct:I
    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    move-result-object v0
    const-string v1, "% ("
    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    move-result-object v0
    iget-wide v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->val$done:J
    const-wide/32 v3, 0x100000
    div-long/2addr v1, v3
    invoke-virtual {v0, v1, v2}, Ljava/lang/StringBuilder;->append(J)Ljava/lang/StringBuilder;
    move-result-object v0
    const-string v1, " / "
    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    move-result-object v0
    iget-wide v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->val$total:J
    div-long/2addr v1, v3
    invoke-virtual {v0, v1, v2}, Ljava/lang/StringBuilder;->append(J)Ljava/lang/StringBuilder;
    move-result-object v0
    const-string v1, " MB)"
    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    move-result-object v0
    invoke-virtual {v0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;
    move-result-object v0
    iget-object v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    const-string v2, "zinerom_ota_download"
    invoke-static {v1, v2, v0}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$300(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;Ljava/lang/String;)V
    iget-object v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$7;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    const-string v2, "zinerom_ota_status"
    invoke-static {v1, v2, v0}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$300(Lcom/zinerom/settings/ZineRomOtaFragment;Ljava/lang/String;Ljava/lang/String;)V
    return-void
.end method
