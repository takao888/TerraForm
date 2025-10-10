# 既存VPC環境向け Terraform Infrastructure

このプロジェクトは、**既存のVPCとEC2インスタンス**を活用して、Step FunctionsとLambda関数を構築するためのTerraformコードです。

## 🏗️ アーキテクチャ

- **既存VPC**: 既にあるVPCとサブネット構成を利用
- **EC2インスタンス**: 停止中のインスタンスを自動起動
- **Lambda関数**: VPCアクセス有無を選択可能
- **Step Functions**: Lambda関数を統合したワークフロー
- **IAM**: 各サービス用の最小権限設定

## 📁 プロジェクト構造

```
terraform/
├── main.tf                         # メイン設定（すべてのリソース定義）
├── variables.tf                    # 変数定義
├── outputs.tf                      # 出力値
├── terraform.tfvars.example        # 設定例ファイル
├── lambda-template.py              # Lambdaテンプレートコード
├── step-functions-definition.json  # Step Functions定義
├── lambda-packages/                # Lambda ZIPファイル格納ディレクトリ
├── .gitignore
└── README.md                       # このファイル
```

## 🎯 主な特徴

### ✅ EC2インスタンス自動起動
- `aws_ec2_instance_state` リソースで停止中のインスタンスを自動起動
- Terraform実行時に確実にインスタンスがrunning状態になる

### ✅ 既存VPC活用
- 新規VPC作成は不要
- 既存のパブリック・プライベートサブネットを自動検出

### ✅ 柔軟なLambda設定
- VPC接続の有無を関数ごとに選択可能
- 環境変数を関数ごとに設定可能

### ✅ Step Functions統合
- 複数のLambda関数を連携したワークフロー
- エラーハンドリングとリトライ機能内蔵

## 🚀 使用方法

### 1. 前提条件

- Terraform (>= 1.0) がインストールされていること
- AWS CLI が設定されていること
- 既存のVPCとEC2インスタンスがあること
- 適切なAWS権限を持つIAMユーザー/ロールが設定されていること

### 2. 事前準備

**必要な情報を収集:**

```bash
# VPC IDの確認
aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,CidrBlock,Tags[?Key==`Name`].Value|[0]]' --output table

# EC2インスタンス IDの確認
aws ec2 describe-instances --query 'Reservations[*].Instances[*].[InstanceId,State.Name,Tags[?Key==`Name`].Value|[0]]' --output table

# サブネットの確認（Typeタグがあることを確認）
aws ec2 describe-subnets --filters "Name=vpc-id,Values=vpc-xxxxxxxxx" --query 'Subnets[*].[SubnetId,AvailabilityZone,Tags[?Key==`Type`].Value|[0]]' --output table
```

### 3. セットアップ

1. **設定ファイルの作成**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. **設定ファイルの編集**
   `terraform.tfvars` を編集して、実際の環境に合わせて設定：
   
   ```hcl
   # 実際の値に変更してください
   existing_vpc_id = "vpc-1234567890abcdef0"
   
   existing_instance_ids = [
     "i-1234567890abcdef0"  # 起動したいインスタンスID
   ]
   
   # プロジェクト名（リソース名のプレフィックスに使用）
   project_name = "my-project"
   
   # Lambda関数設定
   lambda_functions = [
     {
       name        = "data-processor"
       runtime     = "python3.11"
       handler     = "lambda_function.lambda_handler"
       timeout     = 60
       memory_size = 256
       description = "Data processing function"
       vpc_access  = false  # VPCアクセス不要な場合
       environment_variables = {
         ENV = "prod"
       }
     }
   ]
   ```

### 4. デプロイ

1. **Terraformの初期化**
   ```bash
   terraform init
   ```

2. **プランの確認**
   ```bash
   terraform plan
   ```

3. **リソースの作成**
   ```bash
   terraform apply
   ```

## 🔧 カスタマイズ

### EC2インスタンス追加

複数のインスタンスを起動したい場合：

```hcl
existing_instance_ids = [
  "i-1234567890abcdef0",
  "i-0987654321fedcba1",
  "i-abcdef1234567890"
]
```

### Lambda関数追加

`terraform.tfvars` の `lambda_functions` 配列に追加：

```hcl
lambda_functions = [
  # 既存の関数...
  {
    name        = "new-function"
    runtime     = "python3.11"
    handler     = "lambda_function.lambda_handler"
    timeout     = 120
    memory_size = 512
    description = "New custom function"
    vpc_access  = true   # VPC内リソースアクセス必要な場合
    environment_variables = {
      DATABASE_URL = "postgres://..."
      API_KEY     = "your-api-key"
    }
  }
]
```

### Step Functions ワークフロー変更

`step-functions-definition.json` を編集してワークフローをカスタマイズ：

```json
{
  "Comment": "Custom workflow",
  "StartAt": "CustomTask",
  "States": {
    "CustomTask": {
      "Type": "Task",
      "Resource": "${lambda_functions.your-function}",
      "Next": "NextTask"
    }
  }
}
```

## 📝 Lambda ソースコード管理

### 自動生成コードの場所
- `lambda-packages/` ディレクトリに自動生成されるZIPファイル
- `lambda-template.py` がベーステンプレート

### カスタムコードの追加方法

1. **独自のコードファイルを作成**
   ```bash
   mkdir -p lambda-src/my-function
   echo 'print("Hello World")' > lambda-src/my-function/lambda_function.py
   ```

2. **main.tf の data "archive_file" セクションを変更**
   ```hcl
   data "archive_file" "lambda" {
     for_each = { for func in var.lambda_functions : func.name => func }
     
     type        = "zip"
     source_dir  = "lambda-src/${each.value.name}"  # カスタムディレクトリを指定
     output_path = "${path.cwd}/lambda-packages/${each.value.name}.zip"
   }
   ```

## 🔍 出力情報

デプロイ後に以下の情報が表示されます：

```bash
# 既存インフラ情報
existing_vpc_id = "vpc-xxxxxxxxx"
existing_private_subnet_ids = ["subnet-aaa", "subnet-bbb"]

# EC2起動状況
started_instance_ids = ["i-xxxxxxxxx"]
instance_details = {
  "i-xxxxxxxxx" = {
    instance_type = "t3.micro"
    private_ip = "10.0.1.100"
    state = "running"
  }
}

# Lambda情報
lambda_function_arns = {
  "data-processor" = "arn:aws:lambda:..."
}

# Step Functions情報
step_function_arn = "arn:aws:states:..."
```

## � セキュリティ考慮事項

### IAM権限
- Lambda実行用の最小権限ロール
- Step Functions用のLambda呼び出し権限のみ
- VPCアクセス権限は必要な場合のみ付与

### VPCアクセス
- `vpc_access = false`: インターネット経由のアクセスのみ（推奨）
- `vpc_access = true`: VPC内リソースアクセス可能（必要な場合のみ）

### ログ設定
- CloudWatch Logs に14日間保存
- エラーレベルのログを自動収集

## 🎯 推奨運用方法

### チーム開発

1. **環境分離**
   ```hcl
   project_name = "myproject-dev-john"
   ```

2. **設定ファイル管理**
   ```bash
   # 環境別設定ファイル
   terraform apply -var-file="dev.tfvars"
   terraform apply -var-file="prod.tfvars"
   ```

### 継続的デプロイ

```bash
# CI/CDパイプライン例
terraform init
terraform plan -var-file="$ENV.tfvars" -out=tfplan
terraform apply tfplan
```

## 🗑️ リソースの削除

```bash
# Step FunctionsとLambdaのみ削除（EC2は影響なし）
terraform destroy

# 特定リソースのみ削除
terraform destroy -target=aws_sfn_state_machine.main
```

## 📞 トラブルシューティング

### よくある問題

1. **VPC IDが見つからない**
   ```bash
   # VPC一覧確認
   aws ec2 describe-vpcs
   ```

2. **インスタンスが起動しない**
   ```bash
   # インスタンス状態確認
   aws ec2 describe-instances --instance-ids i-xxxxxxxxx
   ```

3. **サブネットのTypeタグがない**
   ```bash
   # タグ追加
   aws ec2 create-tags --resources subnet-xxxxxxxxx --tags Key=Type,Value=Private
   ```

4. **Lambda関数がVPCに接続できない**
   - セキュリティグループの設定確認
   - NAT Gatewayの設定確認
   - `vpc_access = false` に変更を検討