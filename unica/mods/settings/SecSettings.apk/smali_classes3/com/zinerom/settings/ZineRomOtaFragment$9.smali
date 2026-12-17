.class Lcom/zinerom/settings/ZineRomOtaFragment$9;
.super Ljava/lang/Object;
.source "ZineRomOtaFragment.java"
# interfaces
.implements Ljava/lang/Runnable;
# annotations
.annotation system Ldalvik/annotation/EnclosingMethod;
    value = Lcom/zinerom/settings/ZineRomOtaFragment;->startInstall()V
.end annotation
.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x0
    name = null
.end annotation
# instance fields
.field final synthetic this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
.field final synthetic val$act:Landroidx/fragment/app/FragmentActivity;
.field final synthetic val$twrpPath:Ljava/lang/String;
# direct methods
.method constructor <init>(Lcom/zinerom/settings/ZineRomOtaFragment;Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;)V
    .registers 4
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "()V"
        }
    .end annotation
    iput-object p1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$9;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iput-object p2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$9;->val$act:Landroidx/fragment/app/FragmentActivity;
    iput-object p3, p0, Lcom/zinerom/settings/ZineRomOtaFragment$9;->val$twrpPath:Ljava/lang/String;
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method
# virtual methods
.method public run()V
    .registers 4
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$9;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iget-object v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$9;->val$act:Landroidx/fragment/app/FragmentActivity;
    iget-object v2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$9;->val$twrpPath:Ljava/lang/String;
    invoke-static {v0, v1, v2}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$700(Lcom/zinerom/settings/ZineRomOtaFragment;Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;)V
    return-void
.end method
