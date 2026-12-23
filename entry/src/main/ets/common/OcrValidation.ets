export interface IdentityFields {
  name: string;
  idNumber: string;
  address: string;
  documentValid: boolean;
}

export interface NoticeFields {
  name: string;
  school: string;
  documentValid: boolean;
}

export class OcrValidation {
  static compact(text: string): string {
    return text.replace(/\s/g, '');
  }

  static identity(text: string): IdentityFields {
    const content = OcrValidation.compact(text);
    const name = content.match(/姓名[:：]?([\u4e00-\u9fa5·]{2,12}?)(?=性[别別]|民族|出生|住址|公民|身份证)/);
    const number = content.match(/[1-9]\d{16}[\dXx]/);
    const address = content.match(/住址[:：]?(.+?)(?=公民身份号码|公民身份|身份证号码|身份证号|签发机关|有效期限|$)/);
    return {
      name: name === null ? '' : name[1],
      idNumber: number === null ? '' : number[0].toUpperCase(),
      address: address === null ? '' : address[1],
      documentValid: content.indexOf('姓名') >= 0 && content.indexOf('住址') >= 0 &&
        (content.indexOf('公民身份') >= 0 || content.indexOf('身份证') >= 0)
    };
  }

  static notice(text: string): NoticeFields {
    const content = OcrValidation.compact(text);
    const labeled = content.match(/(?:姓名|录取姓名|考生姓名)[:：]?([\u4e00-\u9fa5·]{2,12}?)(?=同学|专业|性别|学号|考生号|身份证|录取|报到|学校|院校|$)/);
    const recipientLine = text.match(/(?:^|\n)[ \t\u3000]*([\u4e00-\u9fa5· \t\u3000]{2,24}?)[ \t\u3000]*同[ \t\u3000]*学[ \t\u3000]*[:：]/);
    const recipient = content.match(/(?:录取通知书|入学通知书)([\u4e00-\u9fa5·]{2,12})同学[:：]?/);
    const name = labeled !== null ? labeled[1] : (recipient !== null ? recipient[1] :
      (recipientLine === null ? '' : OcrValidation.compact(recipientLine[1])));
    return {
      name: name,
      school: content.indexOf('浙江树人学院') >= 0 ? '浙江树人学院' : '',
      documentValid: content.indexOf('录取通知书') >= 0 || content.indexOf('入学通知书') >= 0
    };
  }

  static validId(number: string): boolean {
    const value = number.trim().toUpperCase();
    if (!/^[1-9]\d{16}[\dX]$/.test(value)) return false;
    const year = Number(value.substring(6, 10));
    const month = Number(value.substring(10, 12));
    const day = Number(value.substring(12, 14));
    const date = new Date(year, month - 1, day);
    if (year < 1900 || date.getFullYear() !== year || date.getMonth() !== month - 1 || date.getDate() !== day ||
      date.getTime() > Date.now()) return false;
    const weights: number[] = [7, 9, 10, 5, 8, 4, 2, 1, 6, 3, 7, 9, 10, 5, 8, 4, 2];
    const checks: string = '10X98765432';
    let total = 0;
    for (let i = 0; i < 17; i++) total += Number(value[i]) * weights[i];
    return checks[total % 11] === value[17];
  }

  static check(notice: NoticeFields, id: IdentityFields, accountName: string): string {
    if (!notice.documentValid || !notice.name) return '录取通知书的标题或姓名不完整，请重新识别';
    if (!id.documentValid || !id.name || !id.address) return '身份证姓名、住址等字段不完整，请上传清晰的人像面';
    if (!OcrValidation.validId(id.idNumber)) return '身份证号码格式、出生日期或校验位不正确，请重新识别并核对';
    if (notice.name !== id.name) return `两张材料姓名不一致：通知书为“${notice.name}”，身份证为“${id.name}”`;
    if (!accountName || id.name !== accountName.trim()) return '证件姓名与当前账号姓名不一致，请核对账号资料';
    if (!notice.school) return '录取通知书学校与浙江树人学院不一致，请核对上传材料';
    return '';
  }
}
