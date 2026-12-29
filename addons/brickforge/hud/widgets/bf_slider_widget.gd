@tool
class_name BFSliderWidget
extends BFOptionWidget
## Slider for an option from 0 to 1, such as a volume.

@export var minimum: float = 0.0
@export var maximum: float = 1.0
@export_range(0.01, 1.0, 0.01) var step: float = 0.05


func _make_control() -> Control:
	var slider: HSlider = HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value_changed.connect(store)
	return slider


func _show_value(value: Variant) -> void:
	(_control as HSlider).set_value_no_signal(float(str(value)))
	_label.text += "  %d%%" % roundi(float(str(value)) * 100.0)
