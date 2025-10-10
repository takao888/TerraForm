import json
import logging
import os

# ログ設定
logger = logging.getLogger()
logger.setLevel(os.environ.get('LOG_LEVEL', 'INFO'))

def lambda_handler(event, context):
    """
    ${function_name} Lambda関数
    ${description}
    """
    logger.info(f"Received event: {json.dumps(event)}")
    
    try:
        # メイン処理をここに実装
        result = {
            'statusCode': 200,
            'function_name': '${function_name}',
            'project_name': os.environ.get('PROJECT_NAME', 'unknown'),
            'vpc_id': os.environ.get('VPC_ID', 'unknown'),
            'message': f'${function_name} executed successfully',
            'input_event': event
        }
        
        logger.info(f"Processing completed successfully: {result}")
        return result
        
    except Exception as e:
        logger.error(f"Error processing request: {str(e)}")
        return {
            'statusCode': 500,
            'error': str(e),
            'function_name': '${function_name}'
        }