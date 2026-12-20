.class Lcom/zinerom/settings/ZineRomOtaFragment$4;
.super Ljava/lang/Object;
.source "ZineRomOtaFragment.java"
# interfaces
.implements Ljava/lang/Runnable;
# annotations
.annotation system Ldalvik/annotation/EnclosingMethod;
    value = Lcom/zinerom/settings/ZineRomOtaFragment;->startDownload()V
.end annotation
.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x0
    name = null
.end annotation
# instance fields
.field final synthetic this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
.field final synthetic val$act:Landroidx/fragment/app/FragmentActivity;
.field final synthetic val$parts:Lorg/json/JSONArray;
.field final synthetic val$total:J
.field final synthetic val$version:Ljava/lang/String;
# direct methods
.method constructor <init>(Lcom/zinerom/settings/ZineRomOtaFragment;Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;Lorg/json/JSONArray;J)V
    .registers 7
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "()V"
        }
    .end annotation
    iput-object p1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iput-object p2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->val$act:Landroidx/fragment/app/FragmentActivity;
    iput-object p3, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->val$version:Ljava/lang/String;
    iput-object p4, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->val$parts:Lorg/json/JSONArray;
    iput-wide p5, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->val$total:J
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method
# virtual methods
.method public run()V
    .registers 7
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->this$0:Lcom/zinerom/settings/ZineRomOtaFragment;
    iget-object v1, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->val$act:Landroidx/fragment/app/FragmentActivity;
    iget-object v2, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->val$version:Ljava/lang/String;
    iget-object v3, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->val$parts:Lorg/json/JSONArray;
    iget-wide v4, p0, Lcom/zinerom/settings/ZineRomOtaFragment$4;->val$total:J
    invoke-static/range {v0 .. v5}, Lcom/zinerom/settings/ZineRomOtaFragment;->access$500(Lcom/zinerom/settings/ZineRomOtaFragment;Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;Lorg/json/JSONArray;J)V
    return-void
.end method
