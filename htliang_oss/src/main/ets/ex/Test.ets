import DefaultCredentialProvider from '../common/auth/DefaultCredentialProvider';
import OSSClientBuilder from '../OSSClientBuilder';
import PutObjectRequest from '../model/PutObjectRequest';
import ClientBuilderConfiguration from '../ClientBuilderConfiguration';
import { SignVersion } from '../common/comm/SignVersion';
import ByteArrayInputStream from '@htliang/java_type/src/main/ets/java/io/ByteArrayInputStream';
import DomainConstants from '../common/DomainConstants';
import fs from '@ohos.file.fs';
import FileInputStream from '@htliang/java_type/src/main/ets/java/io/FileInputStream';
import LogUtils from '../common/utils/LogUtils';

export default class Self {
  static async putObject(data: Uint8Array | fs.File | string): Promise<void> {
    let region = DomainConstants.REGION_CN_GUANGZHOU;
    let endpoint = DomainConstants.PUBLIC_ENDPOINT_CN_GUANGZHOU;
    let bucketName = "xxx";
    let credentialProvider = DefaultCredentialProvider.build("xxx", "xxx", "xxx");

    let ossClient = OSSClientBuilder.create()
      .withEndpoint(`https://${endpoint}`)
      .withCredentialsProvider(credentialProvider)
      .withClientConfiguration(new ClientBuilderConfiguration().withSignatureVersion(SignVersion.V4))// 当前仅支持V4版本
      .withRegion(region)
      .build();

    let openedFile: fs.File | undefined;
    let stream: FileInputStream | undefined;
    try {
      let putObjectRequest: PutObjectRequest;
      if (data instanceof Uint8Array) {
        putObjectRequest = new PutObjectRequest(bucketName, `new${Date.now()}.txt`, new ByteArrayInputStream(data));
      } else {
        let file: fs.File;
        if (typeof data === 'string') {
          openedFile = await fs.open(data, fs.OpenMode.READ_ONLY);
          file = openedFile;
        } else {
          file = data;
        }
        stream = new FileInputStream(file);
        putObjectRequest = new PutObjectRequest(bucketName, file.name, stream);
      }
      putObjectRequest.setSendProgressCallBack((info) => {
        LogUtils.info(`totalSize: ${info.totalSize}, sendSize: ${info.sendSize}`);
      });

      const putObjectResult = await ossClient.putObject(putObjectRequest);
      console.log('putObject success, putObjectResult=', JSON.stringify(putObjectResult));
    } catch (e) {
      console.error("putObject fail for ", JSON.stringify(e))
    } finally {
      if (openedFile) {
        // 请求发送前失败时，ServiceClient 还没有接管输入流。
        if (stream) {
          stream.close();
        } else {
          await fs.close(openedFile);
        }
      }
    }
  }
}