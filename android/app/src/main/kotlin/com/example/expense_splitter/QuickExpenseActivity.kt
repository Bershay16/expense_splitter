package com.example.expense_splitter

import android.app.Activity
import android.app.Dialog
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.text.InputType
import android.view.Gravity
import android.view.View
import android.view.Window
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast

class QuickExpenseActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showExpenseDialog()
    }

    private fun createRoundedBackground(color: Int, radius: Float = 32f): GradientDrawable {
        return GradientDrawable().apply {
            setColor(color)
            cornerRadius = radius
        }
    }

    private fun showExpenseDialog() {
        val dialog = Dialog(this)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))
        
        val mainLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(60, 50, 60, 50)
            background = createRoundedBackground(Color.WHITE)
        }

        // Title
        mainLayout.addView(TextView(this).apply {
            text = "Quick Expense"
            textSize = 20f
            setTextColor(Color.parseColor("#212121"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 30)
            setTypeface(null, android.graphics.Typeface.BOLD)
        })

        // Expense name input
        val expenseNameInput = EditText(this).apply {
            hint = "Expense name"
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
            textSize = 14f
            setTextColor(Color.parseColor("#212121"))
            setHintTextColor(Color.parseColor("#9E9E9E"))
            setPadding(30, 30, 30, 30)
            background = createRoundedBackground(Color.parseColor("#F5F5F5"), 16f)
        }
        mainLayout.addView(expenseNameInput)

        // Spacing
        mainLayout.addView(View(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 20
            )
        })

        // Amount input
        val amountInput = EditText(this).apply {
            hint = "Amount (₹)"
            inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
            textSize = 14f
            setTextColor(Color.parseColor("#212121"))
            setHintTextColor(Color.parseColor("#9E9E9E"))
            setPadding(30, 30, 30, 30)
            background = createRoundedBackground(Color.parseColor("#F5F5F5"), 16f)
        }
        mainLayout.addView(amountInput)

        // Spacing
        mainLayout.addView(View(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 20
            )
        })

        // Number of people input
        val peopleInput = EditText(this).apply {
            hint = "Number of people"
            inputType = InputType.TYPE_CLASS_NUMBER
            textSize = 14f
            setTextColor(Color.parseColor("#212121"))
            setHintTextColor(Color.parseColor("#9E9E9E"))
            setPadding(30, 30, 30, 30)
            background = createRoundedBackground(Color.parseColor("#F5F5F5"), 16f)
        }
        mainLayout.addView(peopleInput)

        // Spacing
        mainLayout.addView(View(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 30
            )
        })

        // Buttons container
        val buttonsLayout = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }

        // Cancel button
        val cancelButton = Button(this).apply {
            text = "Cancel"
            textSize = 14f
            setTextColor(Color.parseColor("#757575"))
            background = createRoundedBackground(Color.parseColor("#F5F5F5"), 16f)
            setPadding(40, 20, 40, 20)
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            ).apply {
                setMargins(0, 0, 10, 0)
            }
            setOnClickListener {
                dialog.dismiss()
                finish()
            }
        }
        buttonsLayout.addView(cancelButton)

        // Calculate button
        val calculateButton = Button(this).apply {
            text = "Calculate"
            textSize = 14f
            setTextColor(Color.WHITE)
            background = createRoundedBackground(Color.parseColor("#2196F3"), 16f)
            setPadding(40, 20, 40, 20)
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            ).apply {
                setMargins(10, 0, 0, 0)
            }
            setOnClickListener {
                val expenseName = expenseNameInput.text.toString().trim()
                val amountStr = amountInput.text.toString().trim()
                val peopleStr = peopleInput.text.toString().trim()

                if (expenseName.isBlank() || amountStr.isBlank() || peopleStr.isBlank()) {
                    Toast.makeText(this@QuickExpenseActivity, "Please fill all fields", Toast.LENGTH_SHORT).show()
                    return@setOnClickListener
                }

                val amount = amountStr.toDoubleOrNull()
                val numberOfPeople = peopleStr.toIntOrNull()

                if (amount == null || amount <= 0) {
                    Toast.makeText(this@QuickExpenseActivity, "Invalid amount", Toast.LENGTH_SHORT).show()
                    return@setOnClickListener
                }

                if (numberOfPeople == null || numberOfPeople <= 0) {
                    Toast.makeText(this@QuickExpenseActivity, "Invalid number of people", Toast.LENGTH_SHORT).show()
                    return@setOnClickListener
                }

                dialog.dismiss()
                showResultDialog(expenseName, amount, numberOfPeople)
            }
        }
        buttonsLayout.addView(calculateButton)

        mainLayout.addView(buttonsLayout)

        dialog.setContentView(mainLayout)
        dialog.setCancelable(true)
        dialog.setOnCancelListener { finish() }
        dialog.show()
    }

    private fun showResultDialog(expenseName: String, amount: Double, numberOfPeople: Int) {
        val amountPerPerson = amount / numberOfPeople
        val floorAmount = kotlin.math.floor(amountPerPerson)
        val totalFloor = floorAmount * numberOfPeople
        val remainder = amount - totalFloor
        val hasRemainder = remainder >= 0.01
        
        val dialog = Dialog(this)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))

        val mainLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(60, 50, 60, 50)
            background = createRoundedBackground(Color.WHITE)
        }

        // Success icon
        mainLayout.addView(TextView(this).apply {
            text = "✓"
            textSize = 40f
            setTextColor(Color.parseColor("#4CAF50"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 20)
            setTypeface(null, android.graphics.Typeface.BOLD)
        })

        // Title
        mainLayout.addView(TextView(this).apply {
            text = "Split Calculated!"
            textSize = 20f
            setTextColor(Color.parseColor("#212121"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 25)
            setTypeface(null, android.graphics.Typeface.BOLD)
        })

        // Expense name
        mainLayout.addView(TextView(this).apply {
            text = expenseName
            textSize = 16f
            setTextColor(Color.parseColor("#212121"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 10)
            setTypeface(null, android.graphics.Typeface.BOLD)
        })

        // Total amount
        mainLayout.addView(TextView(this).apply {
            text = "Total: ₹${String.format("%.2f", amount)}"
            textSize = 14f
            setTextColor(Color.parseColor("#757575"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 25)
        })

        // Divider
        mainLayout.addView(View(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 2
            ).apply {
                setMargins(0, 0, 0, 25)
            }
            setBackgroundColor(Color.parseColor("#E0E0E0"))
        })

        // Amount container
        val amountContainer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(30, 25, 30, 25)
            background = createRoundedBackground(Color.parseColor("#E3F2FD"), 16f)
        }

        // Display floor amount if there's a remainder, otherwise exact amount
        val displayAmount = if (hasRemainder) floorAmount else amountPerPerson
        
        amountContainer.addView(TextView(this).apply {
            text = "₹${String.format("%.0f", displayAmount)}"
            textSize = 32f
            setTextColor(Color.parseColor("#2196F3"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 8)
            setTypeface(null, android.graphics.Typeface.BOLD)
        })

        amountContainer.addView(TextView(this).apply {
            text = "per person"
            textSize = 14f
            setTextColor(Color.parseColor("#2196F3"))
            gravity = Gravity.CENTER
        })

        mainLayout.addView(amountContainer)

        // Spacing
        mainLayout.addView(View(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 20
            )
        })

        // People count
        mainLayout.addView(TextView(this).apply {
            text = "Split among $numberOfPeople ${if (numberOfPeople == 1) "person" else "people"}"
            textSize = 13f
            setTextColor(Color.parseColor("#757575"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, if (hasRemainder) 20 else 30)
        })

        // Remainder notice if applicable
        if (hasRemainder) {
            mainLayout.addView(LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER
                setPadding(20, 15, 20, 15)
                background = createRoundedBackground(Color.parseColor("#FFF3E0"), 12f)
                
                addView(TextView(this@QuickExpenseActivity).apply {
                    text = "⚠ Un-splittable Amount"
                    textSize = 12f
                    setTextColor(Color.parseColor("#F57C00"))
                    gravity = Gravity.CENTER
                    setPadding(0, 0, 0, 8)
                    setTypeface(null, android.graphics.Typeface.BOLD)
                })
                
                addView(TextView(this@QuickExpenseActivity).apply {
                    text = "₹${String.format("%.2f", remainder)} needs to be paid"
                    textSize = 14f
                    setTextColor(Color.parseColor("#E65100"))
                    gravity = Gravity.CENTER
                    setTypeface(null, android.graphics.Typeface.BOLD)
                })
            })
            
            mainLayout.addView(View(this).apply {
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, 30
                )
            })
        }

        // Buttons container
        val buttonsLayout = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }

        // Close button
        val closeButton = Button(this).apply {
            text = "Close"
            textSize = 14f
            setTextColor(Color.parseColor("#757575"))
            background = createRoundedBackground(Color.parseColor("#F5F5F5"), 16f)
            setPadding(40, 20, 40, 20)
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            ).apply {
                setMargins(0, 0, 10, 0)
            }
            setOnClickListener {
                dialog.dismiss()
                finish()
            }
        }
        buttonsLayout.addView(closeButton)

        // Save button
        val saveButton = Button(this).apply {
            text = "Save to App"
            textSize = 14f
            setTextColor(Color.WHITE)
            background = createRoundedBackground(Color.parseColor("#4CAF50"), 16f)
            setPadding(40, 20, 40, 20)
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            ).apply {
                setMargins(10, 0, 0, 0)
            }
            setOnClickListener {
                dialog.dismiss()
                saveExpenseToApp(expenseName, amount, numberOfPeople, amountPerPerson)
            }
        }
        buttonsLayout.addView(saveButton)

        mainLayout.addView(buttonsLayout)

        dialog.setContentView(mainLayout)
        dialog.setCancelable(true)
        dialog.setOnCancelListener { finish() }
        dialog.show()
    }

    private fun saveExpenseToApp(
        expenseName: String,
        amount: Double,
        numberOfPeople: Int,
        amountPerPerson: Double
    ) {
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            prefs.edit().apply {
                putString("flutter.widget_expense_title", expenseName)
                putString("flutter.widget_expense_amount", amount.toString())
                putString("flutter.widget_expense_people", numberOfPeople.toString())
                putString("flutter.widget_expense_per_person", amountPerPerson.toString())
                putLong("flutter.widget_expense_timestamp", System.currentTimeMillis())
                putBoolean("flutter.widget_has_pending_expense", true)
                commit() // Use commit for immediate write
            }

            val intent = Intent(this, MainActivity::class.java).apply {
                action = "SAVE_WIDGET_EXPENSE"
                putExtra("from_widget", true)
                putExtra("expense_title", expenseName)
                putExtra("expense_amount", amount)
                putExtra("expense_people", numberOfPeople)
                putExtra("amount_per_person", amountPerPerson)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            startActivity(intent)

            Toast.makeText(this, "Saving expense...", Toast.LENGTH_SHORT).show()
        } catch (e: Exception) {
            Toast.makeText(this, "Error: ${e.message}", Toast.LENGTH_LONG).show()
        } finally {
            finish()
        }
    }
}
