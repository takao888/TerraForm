# 開発者向けガイド：Lambda & Step Functions ソースコード

## 📁 ファイル配置ルール

### Lambda関数のソースコード配置

```
lambda-src/
├── {関数名}/               # terraform.tfvars の lambda_functions[].name と同じ名前
│   ├── lambda_function.py  # 必須：メインハンドラーファイル
│   ├── requirements.txt    # オプション：依存関係
│   ├── utils.py           # オプション：独自モジュール
│   └── config.json        # オプション：設定ファイル
└── README.md              # このガイド
```

### Step Functions定義ファイル

- **ファイル名**: `step-functions-custom.json` (既に作成済み)
- **場所**: プロジェクトルートディレクトリ
- **形式**: AWS States Language (JSON)

## 🔧 開発手順

### 1. Lambda関数の追加・編集

#### 新しい関数を追加する場合：

1. **terraform.tfvars に関数定義を追加**
   ```hcl
   lambda_functions = [
     # 既存の関数...
     {
       name        = "your-new-function"
       runtime     = "python3.11"
       handler     = "lambda_function.lambda_handler"
       timeout     = 60
       memory_size = 256
       description = "Your custom function"
       vpc_access  = false
       environment_variables = {
         ENV = "prod"
       }
     }
   ]
   ```

2. **ソースコードディレクトリを作成**
   ```bash
   mkdir -p lambda-src/your-new-function
   ```

3. **lambda_function.py を作成**
   ```python
   # lambda-src/your-new-function/lambda_function.py
   import json
   
   def lambda_handler(event, context):
       # 独自の処理をここに実装
       return {
           'statusCode': 200,
           'body': json.dumps('Hello from your function!')
       }
   ```

#### 既存の関数を編集する場合：

1. **該当するディレクトリのファイルを編集**
   ```bash
   # 例：data-processor 関数を編集
   vi lambda-src/data-processor/lambda_function.py
   ```

2. **依存関係がある場合**
   ```bash
   # requirements.txt を作成
   echo "requests==2.28.1" > lambda-src/data-processor/requirements.txt
   ```

### 2. Step Functions ワークフローの編集

#### カスタム定義を作成・編集：

1. **step-functions-custom.json を編集** (既に作成済み)
   ```json
   {
     "Comment": "カスタムワークフロー",
     "StartAt": "YourFirstStep",
     "States": {
       "YourFirstStep": {
         "Type": "Task",
         "Resource": "${lambda_functions.your-function}",
         "Next": "YourSecondStep"
       }
     }
   }
   ```

2. **利用可能な変数**
   - `${lambda_functions.関数名}`: 各Lambda関数のARN
   - 例：`${lambda_functions.data-processor}`, `${lambda_functions.notification-sender}`

## 🚀 デプロイ手順

### 自動デプロイ
```bash
# Terraformが自動的に検出・デプロイ
terraform plan
terraform apply
```

### 動作確認
```bash
# Lambda関数一覧
aws lambda list-functions --query 'Functions[?starts_with(FunctionName, `your-project-name`)].FunctionName'

# Step Functions実行
aws stepfunctions start-execution \
  --state-machine-arn "arn:aws:states:region:account:stateMachine:your-project-name-state-machine" \
  --input '{"test": "data"}'
```

## 🔍 優先順位ルール

### Lambda関数
1. **カスタムソース優先**: `lambda-src/{関数名}/` が存在する場合は使用
2. **テンプレート代替**: カスタムソースがない場合は `lambda-template.py` を使用

### Step Functions
1. **カスタム定義優先**: `step-functions-custom.json` が存在する場合は使用
2. **デフォルト定義代替**: カスタムがない場合は `step-functions-definition.json` を使用

## 📝 開発例

### 実際のデータ処理Lambda
```python
# lambda-src/data-processor/lambda_function.py
import json
import boto3

def lambda_handler(event, context):
    # S3からデータを取得
    s3 = boto3.client('s3')
    bucket = event['bucket']
    key = event['key']
    
    # データ処理
    obj = s3.get_object(Bucket=bucket, Key=key)
    data = json.loads(obj['Body'].read())
    
    # 変換処理
    processed = transform_data(data)
    
    # 結果を返す
    return {
        'statusCode': 200,
        'processedData': processed,
        'recordCount': len(processed)
    }

def transform_data(data):
    # 実際の変換ロジック
    return [item for item in data if item.get('valid', True)]
```

### カスタムStep Functions
```json
{
  "Comment": "データ処理パイプライン",
  "StartAt": "ValidateInput",
  "States": {
    "ValidateInput": {
      "Type": "Task", 
      "Resource": "${lambda_functions.input-validator}",
      "Next": "ProcessData"
    },
    "ProcessData": {
      "Type": "Task",
      "Resource": "${lambda_functions.data-processor}",
      "Next": "SendResults"
    },
    "SendResults": {
      "Type": "Task",
      "Resource": "${lambda_functions.notification-sender}",
      "End": true
    }
  }
}
```

## ⚠️ 注意事項

1. **ディレクトリ名**: terraform.tfvars の関数名と完全一致させる
2. **ハンドラー名**: terraform.tfvars の handler 設定と一致させる
3. **権限**: Lambda関数が必要なAWSサービスにアクセスできることを確認
4. **VPCアクセス**: 必要な場合のみ `vpc_access = true` に設定
5. **依存関係**: requirements.txt がある場合は適切にインストール

## 🤝 チーム開発

1. **コード共有**: `lambda-src/` ディレクトリをGitで管理
2. **設定分離**: 各開発者が独自の `terraform.tfvars` を使用
3. **テスト環境**: プロジェクト名を変えて環境分離