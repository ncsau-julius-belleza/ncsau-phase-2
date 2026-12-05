 // Enhance accessibility: update aria-expanded on summary toggle
$(document).ready(function() {
  $(document).on('click keydown', 'details.req summary', function(e) {
    if (e.type === 'click' || e.key === 'Enter' || e.key === ' ') {
      var $details = $(this).parent();
      setTimeout(function() {
        var expanded = $details.prop('open');
        $(e.target).attr('aria-expanded', expanded);
      }, 10);
    }
  });

  // On form submit, prevent default and filter results
  $('#programSearchForm').on('submit', function(e) {
    e.preventDefault();
    var searchTerm = $('#programSearchInput').val().toLowerCase().trim();
    filterPrograms(searchTerm);
  });

  // Also filter as user types (optional, for better UX)
  $('#programSearchInput').on('input', function() {
    var searchTerm = $(this).val().toLowerCase().trim();
    filterPrograms(searchTerm);
  });

  function filterPrograms(searchTerm) {
    var found = false;
    $('.program-result').each(function() {
      var programName = $(this).data('program-name').toLowerCase();
      // Simple substring match; can be enhanced for more fields
      if (searchTerm === '' || programName.indexOf(searchTerm) !== -1) {
        $(this).show();
        found = true;
      } else {
        $(this).hide();
      }
    });
    // Show/hide no results message
    if (!found) {
      $('#noResultsMessage').show();
    } else {
      $('#noResultsMessage').hide();
    }
  }
});