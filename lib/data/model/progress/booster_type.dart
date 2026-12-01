// f2f: alan modeli — tools/domain_models.py üretir; elle değiştirme (alan eklemek: add-field)
import 'package:json_annotation/json_annotation.dart';

@JsonEnum(fieldRename: FieldRename.snake)
enum BoosterType {
  freezeTime,
  magicWand,
  colorBox,
  hint,
  extraTime,
}
