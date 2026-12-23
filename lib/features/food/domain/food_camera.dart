import '../../../core/camera/photo_camera.dart';
import 'food.dart';

/// Foto do prato e os alimentos que parecem estar nele. É só um palpite: a
/// pessoa confere e diz quanto comeu.
typedef FoodCamera = PhotoCamera<Set<Food>>;
