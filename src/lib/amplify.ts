import { Amplify } from 'aws-amplify';

// Configure Amplify with environment variables
// These will be set by Amplify Gen 2 automatically, or manually via .env
export function configureAmplify() {
  Amplify.configure({
    Auth: {
      Cognito: {
        userPoolId: import.meta.env.PUBLIC_USER_POOL_ID ?? '',
        userPoolClientId: import.meta.env.PUBLIC_USER_POOL_CLIENT_ID ?? '',
        identityPoolId: import.meta.env.PUBLIC_IDENTITY_POOL_ID ?? '',
      },
    },
    Storage: {
      S3: {
        bucket: import.meta.env.PUBLIC_STORAGE_BUCKET ?? '',
        region: import.meta.env.PUBLIC_AWS_REGION ?? 'eu-central-1',
      },
    },
  });
}
