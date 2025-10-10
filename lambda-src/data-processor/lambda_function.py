import json
import logging

# サンプル: データ処理Lambda関数
# このファイルは別の開発者が実装する

logger = logging.getLogger()
logger.setLevel(logging.INFO)

def lambda_handler(event, context):
    """
    データ処理用Lambda関数
    別の開発者が実装予定
    """
    logger.info("Data processor function started")
    
    try:
        # ここに実際のデータ処理ロジックを実装
        input_data = event.get('data', {})
        
        # 例: データ変換処理
        processed_data = {
            'original': input_data,
            'processed_at': context.aws_request_id,
            'status': 'processed'
        }
        
        logger.info(f"Data processed successfully: {processed_data}")
        
        return {
            'statusCode': 200,
            'body': processed_data
        }
        
    except Exception as e:
        logger.error(f"Error processing data: {str(e)}")
        return {
            'statusCode': 500,
            'error': str(e)
        }